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
import 'package:pos_mobile_app/services/cache_cleanup_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test(
      'clearCache menghapus file temp dan foto product_* yatim tanpa menyentuh foto aktif atau sqlite',
      () async {
    final rootDir = Directory.systemTemp.createTempSync('kasir_cache_test_');
    addTearDown(() {
      if (rootDir.existsSync()) rootDir.deleteSync(recursive: true);
    });

    final tempDir = Directory(p.join(rootDir.path, 'tmp'))..createSync();
    final exportsDir = Directory(p.join(tempDir.path, 'exports'))..createSync();
    final appDir = Directory(p.join(rootDir.path, 'docs'))..createSync();

    // File temp yang harus dihapus
    final tempExport = File(p.join(exportsDir.path, 'laporan.pdf'))
      ..writeAsBytesSync(List<int>.filled(1024, 1));
    final tempScratch = File(p.join(tempDir.path, 'picker_tmp.jpg'))
      ..writeAsBytesSync(List<int>.filled(512, 2));

    // File dokumen: 1 foto produk aktif, 1 avatar aktif, 1 foto yatim, 1 database sqlite
    final activeProductImg = File(p.join(appDir.path, 'product_active.jpg'))
      ..writeAsBytesSync(List<int>.filled(256, 3));
    final activeAvatarImg = File(p.join(appDir.path, 'product_avatar.jpg'))
      ..writeAsBytesSync(List<int>.filled(256, 4));
    final orphanProductImg = File(p.join(appDir.path, 'product_orphan.jpg'))
      ..writeAsBytesSync(List<int>.filled(2048, 5));
    final sqliteFile = File(p.join(appDir.path, AppDatabase.databaseFileName))
      ..writeAsBytesSync(List<int>.filled(4096, 6));

    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.insertBarang(
      BarangCompanion.insert(
        nama: 'Kopi',
        kategori: 'Minuman',
        harga: 12000,
        gambarPath: Value(activeProductImg.path),
      ),
    );

    final service = CacheCleanupService(
      tempDirOverride: () async => tempDir,
      appDirOverride: () async => appDir,
    );

    final result = await service.clearCache(
      db: db,
      activeAvatarPath: activeAvatarImg.path,
    );

    expect(result.deletedFiles, 3);
    expect(result.freedBytes, 1024 + 512 + 2048);

    expect(tempExport.existsSync(), isFalse);
    expect(tempScratch.existsSync(), isFalse);
    expect(orphanProductImg.existsSync(), isFalse);

    // File aktif & database harus tetap utuh
    expect(activeProductImg.existsSync(), isTrue);
    expect(activeAvatarImg.existsSync(), isTrue);
    expect(sqliteFile.existsSync(), isTrue);
  });

  testWidgets('SystemSettingsScreen Bersihkan Cache menampilkan jumlah file terhapus',
      (tester) async {
    final rootDir = Directory.systemTemp.createTempSync('kasir_cache_ui_');
    addTearDown(() {
      if (rootDir.existsSync()) rootDir.deleteSync(recursive: true);
    });
    final tempDir = Directory(p.join(rootDir.path, 'tmp'))..createSync();
    final appDir = Directory(p.join(rootDir.path, 'docs'))..createSync();
    File(p.join(tempDir.path, 'temp_report.pdf'))
        .writeAsBytesSync(List<int>.filled(2048, 7));

    final db = AppDatabase(NativeDatabase.memory());
    final service = CacheCleanupService(
      tempDirOverride: () async => tempDir,
      appDirOverride: () async => appDir,
    );

    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          cacheCleanupServiceProvider.overrideWithValue(service),
        ],
        child: const MaterialApp(home: SystemSettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final cacheTile = find.byKey(const ValueKey('systemClearCacheTile'));
    await tester.ensureVisible(cacheTile);
    await tester.pumpAndSettle();
    await tester.tap(cacheTile);
    for (var i = 0;
        i < 30 && find.textContaining('Cache dibersihkan:').evaluate().isEmpty;
        i++) {
      await tester.pump(const Duration(milliseconds: 50));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
    }
    await tester.pumpAndSettle();

    expect(find.textContaining('Cache dibersihkan: 1 file dihapus'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await db.close();
  });
}
