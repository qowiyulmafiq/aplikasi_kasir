import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:excel/excel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path/path.dart' as p;
import 'package:pos_mobile_app/core/theme/app_theme.dart';
import 'package:pos_mobile_app/data/database/app_database.dart';
import 'package:pos_mobile_app/providers/cart_provider.dart';
import 'package:pos_mobile_app/providers/cloudflare_sync_provider.dart';
import 'package:pos_mobile_app/providers/database_provider.dart';
import 'package:pos_mobile_app/providers/history_provider.dart';
import 'package:pos_mobile_app/providers/operational_settings_provider.dart';
import 'package:pos_mobile_app/screens/inventory/inventory_form_screen.dart';
import 'package:pos_mobile_app/screens/pos/widgets/cart_bottom_sheet.dart';
import 'package:pos_mobile_app/services/cloudflare_sync_service.dart';
import 'package:pos_mobile_app/services/excel_import_service.dart';
import 'package:pos_mobile_app/services/secure_storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:sqlite3/sqlite3.dart' as sqlite;

class _InMemorySecureStorage extends SecureStorageService {
  final Map<String, String> store = {};

  @override
  Future<String?> read(String key) async => store[key];

  @override
  Future<void> write(String key, String value) async => store[key] = value;

  @override
  Future<void> delete(String key) async => store.remove(key);
}

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('AppTheme memakai font lokal PlusJakartaSans tanpa fetch jaringan', () {
    final theme = AppTheme.buildTheme(brightness: Brightness.light);
    expect(theme.textTheme.bodyMedium?.fontFamily, 'PlusJakartaSans');
  });

  test('CloudflareSyncNotifier memigrasikan API token lama ke secure storage',
      () async {
    SharedPreferences.setMockInitialValues({
      'cloudflare_worker_url': 'https://sync.example.workers.dev',
      'cloudflare_api_token': 'legacy-plain-token',
    });

    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final secure = _InMemorySecureStorage();

    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        secureStorageServiceProvider.overrideWithValue(secure),
      ],
    );
    addTearDown(container.dispose);

    // Trigger load dan beri waktu microtask async selesai.
    container.read(cloudflareSyncProvider);
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(container.read(cloudflareSyncProvider).apiToken, 'legacy-plain-token');
    expect(secure.store['cloudflare_api_token'], 'legacy-plain-token');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('cloudflare_api_token'), isNull);

    // Simpan konfigurasi baru -> tetap masuk secure storage, tidak ke plaintext.
    await container.read(cloudflareSyncProvider.notifier).saveConfig(
          workerUrl: 'https://sync.example.workers.dev',
          apiToken: 'token-baru',
        );
    expect(secure.store['cloudflare_api_token'], 'token-baru');
    expect(prefs.getString('cloudflare_api_token'), isNull);
  });

  test(
      'aturan kelolaStok, kurangiStok, dan InsufficientStockException berjalan konsisten di DB',
      () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final idNonStock = await db.insertBarang(
      BarangCompanion.insert(
        nama: 'Jasa Bungkus Kado',
        kategori: 'Lainnya',
        harga: 5000,
        stok: const Value(0),
        kelolaStok: const Value(false),
      ),
    );
    final idStock = await db.insertBarang(
      BarangCompanion.insert(
        nama: 'Teh Botol',
        kategori: 'Minuman',
        harga: 7000,
        stok: const Value(2),
        kelolaStok: const Value(true),
      ),
    );

    // 1. Produk non-stok boleh checkout walau cekStokTersedia=true dan stoknya tidak turun jadi negatif.
    final trx1 = await db.simpanTransaksi(
      totalHarga: 5000,
      kurangiStok: true,
      cekStokTersedia: true,
      rincianKeranjang: [
        DetailTransaksiCompanion(
          idBarang: Value(idNonStock),
          namaBarang: const Value('Jasa Bungkus Kado'),
          kuantitas: const Value(3),
          hargaSatuan: const Value(5000),
          subtotal: const Value(15000),
        ),
      ],
    );
    final nonStockAfter =
        await (db.select(db.barang)..where((b) => b.id.equals(idNonStock)))
            .getSingle();
    expect(nonStockAfter.stok, 0);

    // Void dengan restock tidak boleh menambah stok produk kelolaStok=false.
    await db.batalkanTransaksi(trx1, kembalikanStok: true);
    final nonStockAfterCancel =
        await (db.select(db.barang)..where((b) => b.id.equals(idNonStock)))
            .getSingle();
    expect(nonStockAfterCancel.stok, 0);

    // 2. cekStokTersedia=true menolak transaksi melebihi stok secara atomis.
    await expectLater(
      () => db.simpanTransaksi(
        totalHarga: 21000,
        kurangiStok: true,
        cekStokTersedia: true,
        rincianKeranjang: [
          DetailTransaksiCompanion(
            idBarang: Value(idStock),
            namaBarang: const Value('Teh Botol'),
            kuantitas: const Value(3),
            hargaSatuan: const Value(7000),
            subtotal: const Value(21000),
          ),
        ],
      ),
      throwsA(isA<InsufficientStockException>()),
    );
    // Pastikan transaksi tidak tersimpan & stok tidak berubah.
    final allTrx = await db.select(db.transaksi).get();
    expect(allTrx, hasLength(1));

    // 3. kurangiStok=false tidak memotong stok barang.
    await db.simpanTransaksi(
      totalHarga: 7000,
      kurangiStok: false,
      rincianKeranjang: [
        DetailTransaksiCompanion(
          idBarang: Value(idStock),
          namaBarang: const Value('Teh Botol'),
          kuantitas: const Value(1),
          hargaSatuan: const Value(7000),
          subtotal: const Value(7000),
        ),
      ],
    );
    final stockAfterDisabled =
        await (db.select(db.barang)..where((b) => b.id.equals(idStock)))
            .getSingle();
    expect(stockAfterDisabled.stok, 2);
  });

  testWidgets('CartBottomSheet tombol + mematuhi batas stok dan tidak bisa bypass',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'enableStockManagement': true,
      'allowZeroStockSales': false,
    });
    final db = AppDatabase(NativeDatabase.memory());

    final barangId = await db.insertBarang(
      BarangCompanion.insert(
        nama: 'Roti Terbatas',
        kategori: 'Makanan',
        harga: 10000,
        stok: const Value(2),
        kelolaStok: const Value(true),
      ),
    );
    final barang =
        await (db.select(db.barang)..where((b) => b.id.equals(barangId)))
            .getSingle();

    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
      ],
    );
    addTearDown(container.dispose);

    // Tunggu prefs operasional termuat.
    container.read(operationalSettingsNotifierProvider);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    container.read(cartProvider.notifier).addItem(barang);
    container.read(cartProvider.notifier).addItem(barang);
    expect(container.read(cartProvider).single.kuantitas, 2);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => CartBottomSheet.show(context),
                child: const Text('Buka'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();

    // Tap '+' saat qty sudah 2 == stok 2 -> harus diblokir!
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    expect(container.read(cartProvider).single.kuantitas, 2);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await db.close();
  });

  testWidgets(
      'InventoryFormScreen mempertahankan kategori kustom saat mengedit barang',
      (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    await db.insertKategori(KategoriCompanion.insert(nama: 'Kopi Spesial'));

    final customBarang = BarangData(
      id: 10,
      nama: 'V60 Gayo',
      kategori: 'Kopi Spesial',
      harga: 28000,
      gambarPath: null,
      stok: 15,
      stokMinimal: 3,
      kelolaStok: true,
      isSynced: false,
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
        ],
        child: MaterialApp(
          home: InventoryFormScreen(barangToEdit: customBarang),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Dropdown tetap menampilkan 'Kopi Spesial', bukan ter-reset ke 'Umum'.
    expect(find.text('Kopi Spesial'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await db.close();
  });

  test('updateKategori memindahkan barang ke nama baru & batchInsertBarang mendaftarkan kategori baru',
      () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final katId =
        await db.insertKategori(KategoriCompanion.insert(nama: 'Jajanan'));
    await db.insertBarang(
      BarangCompanion.insert(
        nama: 'Risoles',
        kategori: 'Jajanan',
        harga: 3000,
        isSynced: const Value(true),
      ),
    );

    final kat =
        (await db.getAllKategori()).firstWhere((k) => k.id == katId);
    await db.updateKategori(kat.copyWith(nama: 'Cemilan'));

    final barangAfter = (await db.getAllBarang()).single;
    expect(barangAfter.kategori, 'Cemilan');
    expect(barangAfter.isSynced, isFalse);

    // Batch insert dengan kategori baru 'Frozen Food' otomatis membuat kategori tersebut.
    await db.batchInsertBarang([
      BarangCompanion.insert(
        nama: 'Nugget',
        kategori: 'Frozen Food',
        harga: 25000,
      ),
    ]);
    final allKat = await db.getAllKategori();
    expect(allKat.any((k) => k.nama == 'Frozen Food'), isTrue);
  });

  test('ExcelImportService mengurai format harga desimal dan validasi panjang nama',
      () {
    expect(ExcelImportService.parsePriceText('Rp 15.000,00'), 15000);
    expect(ExcelImportService.parsePriceText('15000.00'), 15000);
    expect(ExcelImportService.parsePriceText('Rp 15.000'), 15000);
    expect(ExcelImportService.parsePriceText('15,000'), 15000);
    expect(ExcelImportService.parsePriceText('15,000.50'), 15001);
    expect(ExcelImportService.parsePriceText('-5000'), -5000);

    final excel = Excel.createExcel();
    final sheet = excel[excel.getDefaultSheet()!];
    sheet.appendRow([
      TextCellValue('Nama Barang'),
      TextCellValue('Kategori'),
      TextCellValue('Harga'),
      TextCellValue('Stok'),
    ]);
    sheet.appendRow([
      TextCellValue('A' * 300),
      TextCellValue('Elektronik'),
      TextCellValue('Rp 15.000,00'),
      const IntCellValue(8),
    ]);
    sheet.appendRow([
      TextCellValue('Harga Negatif'),
      TextCellValue('Umum'),
      TextCellValue('-1000'),
      const IntCellValue(5),
    ]);

    final bytes = excel.encode()!;
    final result = ExcelImportService.parseExcelBytes(bytes);

    expect(result.error, isNull);
    expect(result.sukses, 1);
    expect(result.dilewati, 1);
    expect(result.items.single.nama.value.length, 255);
    expect(result.items.single.harga.value, 15000);
    expect(result.items.single.kategori.value, 'Elektronik');
    expect(result.items.single.stok.value, 8);
  });

  test(
      'migrasi v7->v8, delta stok multi-perangkat, hapus kategori, paginasi pull, dan urutan kronologis riwayat',
      () async {
    final dir = await Directory.systemTemp.createTemp('pos_v7_migration_');
    addTearDown(() => dir.delete(recursive: true));
    final file = File(p.join(dir.path, 'legacy_v7.sqlite'));

    final raw = sqlite.sqlite3.open(file.path);
    raw.execute('''
      CREATE TABLE barang (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        nama TEXT NOT NULL,
        kategori TEXT NOT NULL,
        harga INTEGER NOT NULL,
        gambar_path TEXT NULL,
        stok INTEGER NOT NULL DEFAULT 0,
        stok_minimal INTEGER NOT NULL DEFAULT 5,
        kelola_stok INTEGER NOT NULL DEFAULT 1,
        is_synced INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL DEFAULT (strftime('%s', CURRENT_TIMESTAMP)),
        updated_at INTEGER NOT NULL DEFAULT (strftime('%s', CURRENT_TIMESTAMP)),
        sync_id TEXT NULL
      );
      CREATE TABLE transaksi (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        total_harga INTEGER NOT NULL,
        tanggal_transaksi INTEGER NOT NULL DEFAULT (strftime('%s', CURRENT_TIMESTAMP)),
        is_synced INTEGER NOT NULL DEFAULT 0,
        subtotal INTEGER NULL,
        pajak INTEGER NULL,
        persentase_pajak REAL NULL,
        metode_pembayaran TEXT NULL,
        nominal_bayar INTEGER NULL,
        kembalian INTEGER NULL,
        nama_kasir TEXT NULL,
        status TEXT NOT NULL DEFAULT 'selesai',
        dibatalkan_pada INTEGER NULL,
        sync_id TEXT NULL,
        updated_at INTEGER NULL
      );
      CREATE TABLE detail_transaksi (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        id_transaksi INTEGER NOT NULL REFERENCES transaksi(id),
        id_barang INTEGER NOT NULL,
        nama_barang TEXT NULL,
        kuantitas INTEGER NOT NULL,
        harga_satuan INTEGER NOT NULL,
        subtotal INTEGER NOT NULL
      );
      CREATE TABLE kategori (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        nama TEXT NOT NULL,
        sync_id TEXT NULL,
        updated_at INTEGER NULL
      );
      CREATE TABLE deleted_barang (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        barang_id INTEGER NOT NULL,
        sync_id TEXT NULL,
        deleted_at INTEGER NOT NULL DEFAULT (strftime('%s', CURRENT_TIMESTAMP))
      );
      INSERT INTO kategori (id, nama, sync_id) VALUES (1, 'Umum', 'kat-umum');
      INSERT INTO kategori (id, nama, sync_id) VALUES (2, 'Lama', 'kat-lama');
      INSERT INTO barang (id, nama, kategori, harga, stok, is_synced, sync_id)
        VALUES (1, 'Susu UHT', 'Lama', 12000, 10, 1, 'barang-susu');
      PRAGMA user_version = 7;
    ''');
    raw.dispose();

    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);

    // 1. Jual 2 pcs -> stok jadi 8, pending delta -2.
    await db.simpanTransaksi(
      totalHarga: 24000,
      rincianKeranjang: const [
        DetailTransaksiCompanion(
          idBarang: Value(1),
          namaBarang: Value('Susu UHT'),
          kuantitas: Value(2),
          hargaSatuan: Value(12000),
          subtotal: Value(24000),
        ),
      ],
    );
    final deltas = await db.getPendingStockDeltas();
    expect(deltas['barang-susu']?.delta, -2);

    // 2. Hapus kategori 'Lama' -> masuk outbox deleted_kategori.
    await db.deleteKategori(2, 'Lama');
    final delKats = await db.getDeletedKategoriEntries();
    expect(delKats.single.syncId, 'kat-lama');

    // 3. Simulasikan sync dengan push stockDelta + deletedKategori + paginated pull (2 halaman).
    final pushedBodies = <Map<String, dynamic>>[];
    var pullCount = 0;

    final mockClient = MockClient((request) async {
      if (request.method == 'POST' && request.url.path == '/sync/push') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        pushedBodies.add(body);
        final appliedDeltas = <String, String>{};
        for (final b in (body['barang'] as List? ?? const [])) {
          final m = b as Map;
          if (m['stockDeltaId'] != null) {
            appliedDeltas[m['syncId'] as String] = m['stockDeltaId'] as String;
          }
        }
        return http.Response(
          jsonEncode({
            'ok': true,
            'serverTime': '2026-12-30T16:00:00.000Z',
            'ack': {
              'kategoriSyncIds': (body['kategori'] as List? ?? [])
                  .map((e) => (e as Map)['syncId'])
                  .toList(),
              'deletedKategoriSyncIds':
                  body['deletedKategoriSyncIds'] as List? ?? [],
              'barangSyncIds': (body['barang'] as List? ?? [])
                  .map((e) => (e as Map)['syncId'])
                  .toList(),
              'deletedBarangSyncIds':
                  body['deletedBarangSyncIds'] as List? ?? [],
              'transaksiSyncIds': (body['transaksi'] as List? ?? [])
                  .map((e) => (e as Map)['syncId'])
                  .toList(),
              'appliedStockDeltas': appliedDeltas,
            },
          }),
          200,
        );
      }

      if (request.method == 'GET' && request.url.path == '/sync/pull') {
        pullCount++;
        if (pullCount == 1) {
          expect(request.url.queryParameters['cursor'], isNull);
          return http.Response(
            jsonEncode({
              'ok': true,
              'serverTime': '2026-12-30T16:00:01.000Z',
              'hasMore': true,
              'nextCursor': '2026-12-30T15:00:00.000Z|remote-trx-old',
              'kategori': [],
              'barang': [
                {
                  'syncId': 'barang-susu',
                  'nama': 'Susu UHT',
                  'kategori': 'Umum',
                  'harga': 12000,
                  // Perangkat lain juga jual 3 pcs -> 10 - 2 - 3 = 5 di server.
                  'stok': 5,
                  'stokMinimal': 5,
                  'kelolaStok': true,
                  'createdAt': '2026-12-30T10:00:00.000Z',
                  'updatedAt': '2026-12-30T16:00:00.000Z',
                  'deletedAt': null,
                }
              ],
              'transaksi': [
                {
                  'syncId': 'remote-trx-old',
                  'totalHarga': 12000,
                  'status': 'selesai',
                  'tanggalTransaksi': '2025-01-01T08:00:00.000Z',
                  'updatedAt': '2025-01-01T08:00:00.000Z',
                  'details': [],
                },
              ],
            }),
            200,
          );
        }
        // Halaman kedua pull
        expect(
          request.url.queryParameters['cursor'],
          '2026-12-30T15:00:00.000Z|remote-trx-old',
        );
        return http.Response(
          jsonEncode({
            'ok': true,
            'serverTime': '2026-12-30T16:00:02.000Z',
            'hasMore': false,
            'nextCursor': null,
            'kategori': [],
            'barang': [],
            'transaksi': [
              {
                'syncId': 'remote-trx-mid',
                'totalHarga': 36000,
                'status': 'selesai',
                'tanggalTransaksi': '2026-06-15T09:00:00.000Z',
                'updatedAt': '2026-06-15T09:00:00.000Z',
                'details': [],
              },
            ],
          }),
          200,
        );
      }

      return http.Response('Not Found', 404);
    });

    final service = CloudflareSyncService(client: mockClient);
    final res = await service.performSync(
      workerUrl: 'https://sync.example.workers.dev',
      apiToken: 'tok-ok',
      storeId: 'toko-1',
      db: db,
    );

    expect(res.success, isTrue);
    expect(pullCount, 2);
    // serverTime memakai timestamp halaman pertama agar aman dari gap.
    expect(res.serverTime, '2026-12-30T16:00:01.000Z');
    expect(res.pulledTransaksi, 2);
    expect(await db.getDeletedKategoriEntries(), isEmpty);
    expect(await db.getPendingStockDeltas(), isEmpty);

    // Payload push mengandung stockDelta=-2 dan deletedKategoriSyncIds=['kat-lama'].
    final barangPush = pushedBodies.firstWhere((b) => b.containsKey('barang'));
    final pushedSusu = (barangPush['barang'] as List).single as Map;
    expect(pushedSusu['stockDelta'], -2);
    expect(pushedSusu['stockDeltaId'], isNotEmpty);
    final delKatPush =
        pushedBodies.firstWhere((b) => b.containsKey('deletedKategoriSyncIds'));
    expect(delKatPush['deletedKategoriSyncIds'], ['kat-lama']);

    // Stok akhir lokal cocok dengan stok gabungan server (5).
    final susuAfter = (await db.getAllBarang()).single;
    expect(susuAfter.stok, 5);

    // 4. Urutan riwayat kronologis terbaru meski transaksi lama punya ID lokal lebih besar!
    final container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);
    container.read(historyDateFilterProvider.notifier).setFilter(DateFilter.all);
    await container.read(transactionsStreamProvider.future);
    final ordered = container.read(filteredTransactionsProvider);
    expect(ordered, hasLength(3));
    expect(ordered.first.tanggalTransaksi.isAfter(ordered[1].tanggalTransaksi), isTrue);
    expect(ordered[1].syncId, 'remote-trx-mid');
    expect(ordered.last.syncId, 'remote-trx-old');
  });
}
