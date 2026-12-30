import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pos_mobile_app/data/database/app_database.dart';
import 'package:pos_mobile_app/providers/database_provider.dart';
import 'package:pos_mobile_app/screens/profile/system_settings_screen.dart';
import 'package:pos_mobile_app/services/database_backup_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test(
      'backup via VACUUM INTO, inspect, and atomic restore round-trips real SQLite file',
      () async {
    final rootDir = Directory.systemTemp.createTempSync('kasir_backup_e2e_');
    addTearDown(() {
      if (rootDir.existsSync()) {
        rootDir.deleteSync(recursive: true);
      }
    });

    final dbDir = Directory(p.join(rootDir.path, 'db'))..createSync();
    final tempDir = Directory(p.join(rootDir.path, 'tmp'))..createSync();
    final liveFile = File(p.join(dbDir.path, AppDatabase.databaseFileName));

    // 1. Buat database awal dengan 1 barang & 1 transaksi.
    final initialDb = AppDatabase(NativeDatabase(liveFile));
    var initialClosed = false;
    addTearDown(() async {
      if (!initialClosed) await initialDb.close();
    });
    final b1 = await initialDb.insertBarang(
      BarangCompanion.insert(
        nama: 'Kopi Asli',
        kategori: 'Minuman',
        harga: 15000,
        stok: const Value(10),
      ),
    );
    await initialDb.simpanTransaksi(
      totalHarga: 15000,
      subtotal: 15000,
      pajak: 0,
      persentasePajak: 0,
      metodePembayaran: 'tunai',
      nominalBayar: 20000,
      kembalian: 5000,
      namaKasir: 'Andi',
      rincianKeranjang: [
        DetailTransaksiCompanion(
          idBarang: Value(b1),
          namaBarang: const Value('Kopi Asli'),
          kuantitas: const Value(1),
          hargaSatuan: const Value(15000),
          subtotal: const Value(15000),
        ),
      ],
    );

    Uint8List? savedBackupBytes;
    String? savedFileName;

    final service = DatabaseBackupService(
      tempDirOverride: () async => tempDir,
      dbDirOverride: () async => dbDir,
      saveFileOverride: ({
        required String fileName,
        required Uint8List bytes,
      }) async {
        savedFileName = fileName;
        savedBackupBytes = bytes;
        return p.join(rootDir.path, fileName);
      },
      pickFileOverride: () async => (
        name: savedFileName!,
        path: null,
        bytes: savedBackupBytes,
      ),
    );

    // 2. Jalankan backup (VACUUM INTO).
    final outcome = await service.createAndDeliverBackup(
      db: initialDb,
      delivery: BackupDelivery.save,
      now: DateTime(2026, 12, 30, 13, 45),
    );
    expect(outcome.cancelled, isFalse);
    expect(outcome.fileName, 'backup_kasir_2026-12-30_1345.sqlite');
    expect(savedBackupBytes, isNotNull);
    expect(savedBackupBytes!.length, greaterThan(1000));

    // 3. Ubah database aktif (tambah barang baru yang tidak ada di backup).
    await initialDb.insertBarang(
      BarangCompanion.insert(
        nama: 'Barang Setelah Backup',
        kategori: 'Umum',
        harga: 5000,
        stok: const Value(5),
      ),
    );
    expect((await initialDb.getDatabaseCounts()).barangCount, 2);

    // 4. Pilih & inspeksi file backup.
    final inspection = await service.pickAndInspectBackup();
    expect(inspection, isNotNull);
    expect(inspection!.schemaVersion, AppDatabase.currentSchemaVersion);
    expect(inspection.barangCount, 1);
    expect(inspection.transaksiCount, 1);
    expect(inspection.kategoriCount, greaterThanOrEqualTo(5));

    // 5. Pulihkan secara atomis (menutup initialDb dan menimpa liveFile).
    await service.restoreFromInspection(
      currentDb: initialDb,
      inspection: inspection,
    );
    initialClosed = true;

    // 6. Buka ulang database dari liveFile dan pastikan kembali ke kondisi backup.
    final reopenedDb = AppDatabase(NativeDatabase(liveFile));
    addTearDown(reopenedDb.close);

    final countsAfter = await reopenedDb.getDatabaseCounts();
    expect(countsAfter.barangCount, 1);
    expect(countsAfter.transaksiCount, 1);
    final items = await reopenedDb.watchAllBarang().first;
    expect(items.single.nama, 'Kopi Asli');
  });

  test('inspectStagedFile rejects invalid header, missing tables, and future schema',
      () async {
    final tempDir = Directory.systemTemp.createTempSync('kasir_backup_val_');
    addTearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    final service = DatabaseBackupService(tempDirOverride: () async => tempDir);

    // 1. File bukan SQLite.
    final badFile = File(p.join(tempDir.path, 'not_sqlite.sqlite'));
    badFile.writeAsStringSync('Bukan file SQLite sama sekali ' * 10);
    await expectLater(
      () => service.inspectStagedFile(badFile),
      throwsA(isA<DatabaseBackupException>()),
    );
    expect(badFile.existsSync(), isFalse);

    // 2. SQLite valid tapi tanpa tabel Kasir Kulo.
    final wrongDbFile = File(p.join(tempDir.path, 'wrong_app.sqlite'));
    final wrongExec = NativeDatabase(wrongDbFile);
    await wrongExec.ensureOpen(_TestUser(6));
    await wrongExec.runCustom('CREATE TABLE notes (id INTEGER PRIMARY KEY)', const []);
    await wrongExec.close();

    await expectLater(
      () => service.inspectStagedFile(wrongDbFile),
      throwsA(
        isA<DatabaseBackupException>().having(
          (e) => e.message,
          'message',
          contains('Struktur tabel'),
        ),
      ),
    );

    // 3. SQLite dengan skema lebih baru dari aplikasi.
    final futureDbFile = File(p.join(tempDir.path, 'future.sqlite'));
    final futureExec = NativeDatabase(futureDbFile);
    await futureExec.ensureOpen(_TestUser(99));
    await futureExec.close();

    await expectLater(
      () => service.inspectStagedFile(futureDbFile),
      throwsA(
        isA<DatabaseBackupException>().having(
          (e) => e.message,
          'message',
          contains('lebih baru'),
        ),
      ),
    );
  });

  testWidgets(
      'SystemSettingsScreen opens Backup dialog on tablet and saves backup updating lastBackupAt',
      (tester) async {
    final rootDir = Directory.systemTemp.createTempSync('kasir_backup_ui_');
    addTearDown(() {
      if (rootDir.existsSync()) {
        rootDir.deleteSync(recursive: true);
      }
    });

    final db = AppDatabase(NativeDatabase.memory());
    await db.insertBarang(
      BarangCompanion.insert(
        nama: 'Teh Manis',
        kategori: 'Minuman',
        harga: 5000,
        stok: const Value(12),
      ),
    );

    final saveCompleter = Completer<void>();
    String? savedName;

    final service = DatabaseBackupService(
      tempDirOverride: () async => rootDir,
      saveFileOverride: ({
        required String fileName,
        required Uint8List bytes,
      }) async {
        savedName = fileName;
        if (!saveCompleter.isCompleted) saveCompleter.complete();
        return p.join(rootDir.path, fileName);
      },
    );

    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          databaseBackupServiceProvider.overrideWithValue(service),
        ],
        child: const MaterialApp(home: SystemSettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final backupTile = find.byKey(const ValueKey('systemBackupTile'));
    await tester.ensureVisible(backupTile);
    await tester.pumpAndSettle();
    await tester.tap(backupTile);
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsOneWidget);
    expect(find.textContaining('1 barang · 0 transaksi'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('backupSaveButton')));
    for (var i = 0; i < 30 && !saveCompleter.isCompleted; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
    }
    await tester.pumpAndSettle();

    expect(savedName, endsWith('.sqlite'));
    expect(find.textContaining('Backup disimpan:'), findsOneWidget);
    expect(find.textContaining('Backup terakhir:'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await db.close();
  });

  testWidgets(
      'SystemSettingsScreen shows Restore confirmation preview and restores cleanly',
      (tester) async {
    final rootDir = Directory.systemTemp.createTempSync('kasir_restore_ui_');
    addTearDown(() {
      if (rootDir.existsSync()) {
        rootDir.deleteSync(recursive: true);
      }
    });

    final dbDir = Directory(p.join(rootDir.path, 'db'))..createSync();
    final tempDir = Directory(p.join(rootDir.path, 'tmp'))..createSync();
    final liveFile = File(p.join(dbDir.path, AppDatabase.databaseFileName));
    final seedBackupFile = File(p.join(rootDir.path, 'seed_backup.sqlite'));

    // Siapkan berkas backup valid berisi 1 barang (di luar FakeAsync).
    final backupBytes = await tester.runAsync(() async {
      final seedDb = AppDatabase(NativeDatabase.memory());
      await seedDb.insertBarang(
        BarangCompanion.insert(
          nama: 'Produk Backup',
          kategori: 'Umum',
          harga: 9000,
          stok: const Value(7),
        ),
      );
      await seedDb.exportBackupToFile(seedBackupFile.path);
      await seedDb.close();
      return seedBackupFile.readAsBytesSync();
    });

    // Siapkan database aktif di liveFile (kosong).
    final liveDb = AppDatabase(NativeDatabase(liveFile));
    final service = DatabaseBackupService(
      tempDirOverride: () async => tempDir,
      dbDirOverride: () async => dbDir,
      pickFileOverride: () async => (
        name: 'backup_toko.sqlite',
        path: null,
        bytes: backupBytes,
      ),
    );

    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWith((ref) => liveDb),
          databaseBackupServiceProvider.overrideWithValue(service),
        ],
        child: const MaterialApp(home: SystemSettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final restoreTile = find.byKey(const ValueKey('systemRestoreTile'));
    await tester.ensureVisible(restoreTile);
    await tester.pumpAndSettle();
    await tester.tap(restoreTile);
    for (var i = 0; i < 30 && find.byType(Dialog).evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
    }
    await tester.pumpAndSettle();

    expect(find.text('Konfirmasi Pulihkan Data'), findsOneWidget);
    expect(find.text('backup_toko.sqlite'), findsOneWidget);
    expect(find.textContaining('1 barang · 0 transaksi'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('confirmRestoreButton')));
    for (var i = 0; i < 30 && find.byType(Dialog).evaluate().isNotEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
    }
    await tester.pumpAndSettle();

    expect(find.textContaining('Data berhasil dipulihkan'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();

    // Verifikasi isi liveFile setelah restore.
    final restoredName = await tester.runAsync(() async {
      final verifyDb = AppDatabase(NativeDatabase(liveFile));
      final items = await verifyDb.watchAllBarang().first;
      await verifyDb.close();
      return items.single.nama;
    });
    expect(restoredName, 'Produk Backup');
  });
}

class _TestUser extends QueryExecutorUser {
  _TestUser(this.schemaVersion);

  @override
  final int schemaVersion;

  @override
  Future<void> beforeOpen(
    QueryExecutor executor,
    OpeningDetails details,
  ) async {}
}
