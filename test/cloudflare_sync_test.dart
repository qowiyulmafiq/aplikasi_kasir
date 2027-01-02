import 'dart:convert';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pos_mobile_app/data/database/app_database.dart';
import 'package:pos_mobile_app/providers/category_provider.dart';
import 'package:pos_mobile_app/providers/cloudflare_sync_provider.dart';
import 'package:pos_mobile_app/providers/database_provider.dart';
import 'package:pos_mobile_app/providers/inventory_provider.dart';
import 'package:pos_mobile_app/providers/store_settings_provider.dart';
import 'package:pos_mobile_app/screens/inventory/inventory_screen.dart';
import 'package:pos_mobile_app/screens/profile/system_settings_screen.dart';
import 'package:pos_mobile_app/services/cloudflare_sync_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('testConnection memvalidasi URL, token, dan respons /health', () async {
    final mockClient = MockClient((request) async {
      expect(request.url.path, '/health');
      if (request.headers['Authorization'] != 'Bearer secret-ok') {
        return http.Response(
          jsonEncode({'ok': false, 'error': 'Token tidak sesuai.'}),
          401,
        );
      }
      return http.Response(
        jsonEncode({
          'ok': true,
          'database': 'kasir-kulo-db',
          'serverTime': '2026-12-30T15:00:00.000Z',
        }),
        200,
      );
    });

    final service = CloudflareSyncService(client: mockClient);

    final invalidUrl = await service.testConnection(
      workerUrl: 'bukan-url',
      apiToken: 'secret-ok',
    );
    expect(invalidUrl.success, isFalse);

    // Wajib HTTPS untuk host non-lokal (cegah kebocoran Bearer token via HTTP)
    final cleartextRemote = await service.testConnection(
      workerUrl: 'http://kasir-kulo-sync.test.workers.dev',
      apiToken: 'secret-ok',
    );
    expect(cleartextRemote.success, isFalse);
    expect(cleartextRemote.message, contains('https://'));

    // Loopback lokal tetap diizinkan untuk pengujian lokal
    expect(
      CloudflareSyncService.normalizeWorkerUrl('http://127.0.0.1:8787/'),
      'http://127.0.0.1:8787',
    );
    expect(
      CloudflareSyncService.normalizeWorkerUrl('http://localhost:8787'),
      'http://localhost:8787',
    );

    final unauthorized = await service.testConnection(
      workerUrl: 'https://kasir-kulo-sync.test.workers.dev/',
      apiToken: 'salah',
    );
    expect(unauthorized.success, isFalse);
    expect(unauthorized.message, contains('Token'));

    final ok = await service.testConnection(
      workerUrl: 'https://kasir-kulo-sync.test.workers.dev/',
      apiToken: 'secret-ok',
    );
    expect(ok.success, isTrue);
    expect(ok.message, contains('kasir-kulo-db'));
  });

  test(
      'performSync mengirim push per batch, memproses ACK, dan menerapkan pull delta secara atomis',
      () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    // 1. Buat data lokal: 2 barang (1 akan dihapus -> masuk outbox), 1 transaksi.
    final idKeep = await db.insertBarang(
      BarangCompanion.insert(
        nama: 'Es Kopi Lokal',
        kategori: 'Minuman',
        harga: 18000,
        stok: const Value(10),
        gambarPath: const Value('/local/path/kopi.jpg'),
      ),
    );
    final idDelete = await db.insertBarang(
      BarangCompanion.insert(
        nama: 'Barang Dihapus',
        kategori: 'Umum',
        harga: 5000,
        stok: const Value(2),
      ),
    );
    final barangKeep =
        await (db.select(db.barang)..where((b) => b.id.equals(idKeep)))
            .getSingle();
    final barangDel =
        await (db.select(db.barang)..where((b) => b.id.equals(idDelete)))
            .getSingle();

    final trxId = await db.simpanTransaksi(
      totalHarga: 18000,
      subtotal: 18000,
      pajak: 0,
      persentasePajak: 0,
      metodePembayaran: 'qris',
      nominalBayar: 18000,
      kembalian: 0,
      namaKasir: 'Afiq',
      rincianKeranjang: [
        DetailTransaksiCompanion(
          idBarang: Value(idKeep),
          namaBarang: const Value('Es Kopi Lokal'),
          kuantitas: const Value(1),
          hargaSatuan: const Value(18000),
          subtotal: const Value(18000),
        ),
      ],
    );
    final trxLokal = (await db.getTransaksiById(trxId))!;

    await db.deleteBarang(barangDel);

    final pushedPayloads = <Map<String, dynamic>>[];
    Uri? pullUri;

    final mockClient = MockClient((request) async {
      expect(request.headers['Authorization'], 'Bearer tok-123');
      if (request.method == 'POST' && request.url.path == '/sync/push') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        pushedPayloads.add(body);
        return http.Response(
          jsonEncode({
            'ok': true,
            'serverTime': '2026-12-30T15:10:00.000Z',
            'ack': {
              'kategoriSyncIds': (body['kategori'] as List? ?? [])
                  .map((e) => (e as Map)['syncId'])
                  .toList(),
              'barangSyncIds': (body['barang'] as List? ?? [])
                  .map((e) => (e as Map)['syncId'])
                  .toList(),
              'deletedBarangSyncIds':
                  body['deletedBarangSyncIds'] as List? ?? [],
              'transaksiSyncIds': (body['transaksi'] as List? ?? [])
                  .map((e) => (e as Map)['syncId'])
                  .toList(),
            },
          }),
          200,
        );
      }

      if (request.method == 'GET' && request.url.path == '/sync/pull') {
        pullUri = request.url;
        return http.Response(
          jsonEncode({
            'ok': true,
            'serverTime': '2026-12-30T15:10:01.000Z',
            'kategori': [
              {
                'syncId': 'remote-kat-minuman',
                'nama': 'Minuman',
                'updatedAt': '2026-12-30T15:09:00.000Z',
                'deletedAt': null,
              },
              {
                'syncId': 'remote-kat-dessert',
                'nama': 'Dessert',
                'updatedAt': '2026-12-30T15:09:00.000Z',
                'deletedAt': null,
              },
            ],
            'barang': [
              // Update harga barang lokal dari server -> gambarPath lokal harus tetap utuh!
              {
                'syncId': barangKeep.syncId,
                'nama': 'Es Kopi Lokal',
                'kategori': 'Minuman',
                'harga': 19500,
                'stok': 9,
                'stokMinimal': 5,
                'kelolaStok': true,
                'createdAt': '2026-12-30T14:00:00.000Z',
                'updatedAt': '2026-12-30T15:10:00.000Z',
                'deletedAt': null,
              },
              // Produk baru dari perangkat lain
              {
                'syncId': 'remote-barang-brownies',
                'nama': 'Brownies Cokelat',
                'kategori': 'Dessert',
                'harga': 25000,
                'stok': 12,
                'stokMinimal': 3,
                'kelolaStok': true,
                'createdAt': '2026-12-30T15:00:00.000Z',
                'updatedAt': '2026-12-30T15:05:00.000Z',
                'deletedAt': null,
              },
            ],
            'transaksi': [
              // Transaksi baru dari perangkat lain
              {
                'syncId': 'remote-trx-1',
                'localId': 99,
                'totalHarga': 25000,
                'subtotal': 25000,
                'pajak': 0,
                'persentasePajak': 0,
                'metodePembayaran': 'tunai',
                'nominalBayar': 30000,
                'kembalian': 5000,
                'namaKasir': 'Kasir 2',
                'status': 'selesai',
                'tanggalTransaksi': '2026-12-30T15:06:00.000Z',
                'dibatalkanPada': null,
                'updatedAt': '2026-12-30T15:06:00.000Z',
                'details': [
                  {
                    'barangSyncId': 'remote-barang-brownies',
                    'idBarangLokal': 42,
                    'namaBarang': 'Brownies Cokelat',
                    'kuantitas': 1,
                    'hargaSatuan': 25000,
                    'subtotal': 25000,
                  }
                ],
              },
              // Pembatalan transaksi lokal yang datang dari server
              {
                'syncId': trxLokal.syncId,
                'localId': trxLokal.id,
                'totalHarga': 18000,
                'status': 'dibatalkan',
                'tanggalTransaksi': '2026-12-30T15:00:00.000Z',
                'dibatalkanPada': '2026-12-30T15:08:00.000Z',
                'updatedAt': '2026-12-30T15:08:00.000Z',
                'details': [],
              },
            ],
          }),
          200,
        );
      }
      return http.Response('Not found', 404);
    });

    final service = CloudflareSyncService(client: mockClient);
    final result = await service.performSync(
      workerUrl: 'https://kasir-kulo-sync.test.workers.dev',
      apiToken: 'tok-123',
      storeId: 'toko-utama',
      db: db,
      lastSyncCursor: '2026-12-30T14:00:00.000Z',
    );

    expect(result.success, isTrue);
    expect(result.serverTime, '2026-12-30T15:10:01.000Z');
    expect(result.pushedBarang, 1);
    expect(result.pushedDeleted, 1);
    expect(result.pushedTransaksi, 1);
    expect(result.pulledBarang, 2);
    expect(result.pulledTransaksi, 2);

    // Pastikan query pull memakai storeId dan since cursor
    expect(pullUri!.queryParameters['storeId'], 'toko-utama');
    expect(pullUri!.queryParameters['since'], '2026-12-30T14:00:00.000Z');

    // Outbox delete sudah bersih & semua barang/transaksi bertanda synced
    expect(await db.getDeletedBarangEntries(), isEmpty);
    expect(await db.getUnsyncedBarang(), isEmpty);
    expect(await db.getUnsyncedTransaksi(), isEmpty);

    // Kategori 'Minuman' tidak terduplikasi dan 'Dessert' ditambahkan
    final allKat = await db.getAllKategori();
    expect(allKat.where((k) => k.nama == 'Minuman'), hasLength(1));
    expect(allKat.any((k) => k.nama == 'Dessert'), isTrue);

    // Barang lokal ter-update harganya tapi gambarPath lokal tidak hilang
    final keepAfter =
        await (db.select(db.barang)..where((b) => b.id.equals(idKeep)))
            .getSingle();
    expect(keepAfter.harga, 19500);
    expect(keepAfter.gambarPath, '/local/path/kopi.jpg');

    // Barang baru dari remote tersimpan
    final allBarang = await db.getAllBarang();
    expect(allBarang.any((b) => b.nama == 'Brownies Cokelat'), isTrue);

    // Transaksi lokal berubah jadi dibatalkan, transaksi remote masuk beserta detailnya
    final trxLokalAfter = (await db.getTransaksiById(trxId))!;
    expect(trxLokalAfter.status, 'dibatalkan');
    final allTrx = await db.select(db.transaksi).get();
    expect(allTrx, hasLength(2));
    final remoteTrx = allTrx.firstWhere((t) => t.syncId == 'remote-trx-1');
    final remoteDetails = await db.getDetailTransaksi(remoteTrx.id);
    expect(remoteDetails, hasLength(1));
    expect(remoteDetails.single.nama, 'Brownies Cokelat');

    // Pastikan payload push menyertakan storeId yang benar
    expect(pushedPayloads.every((p) => p['storeId'] == 'toko-utama'), isTrue);
  });

  test(
      'saveConfig otomatis reset lastSyncCursor dan isSynced saat pindah Worker URL atau Store ID',
      () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final id = await db.insertBarang(
      BarangCompanion.insert(
        nama: 'Teh Tarik',
        kategori: 'Minuman',
        harga: 10000,
      ),
    );
    final b =
        await (db.select(db.barang)..where((x) => x.id.equals(id))).getSingle();
    await db.markBarangAsSyncedBySyncIds([b.syncId!]);
    expect(await db.getUnsyncedBarang(), isEmpty);

    final mockClient = MockClient((request) async {
      if (request.url.path == '/sync/push') {
        return http.Response(
          jsonEncode({'ok': true, 'serverTime': '2026-12-30T15:00:00.000Z', 'ack': {}}),
          200,
        );
      }
      return http.Response(
        jsonEncode({
          'ok': true,
          'serverTime': '2026-12-30T15:00:01.000Z',
          'kategori': [],
          'barang': [],
          'transaksi': [],
        }),
        200,
      );
    });

    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        cloudflareSyncServiceProvider
            .overrideWithValue(CloudflareSyncService(client: mockClient)),
      ],
    );
    addTearDown(container.dispose);

    final notifier = container.read(cloudflareSyncProvider.notifier);
    await notifier.saveConfig(
      workerUrl: 'https://server-a.workers.dev',
      apiToken: 'tok-a',
      storeId: 'toko-a',
    );
    final syncRes = await notifier.syncNow();
    expect(syncRes.success, isTrue);
    expect(container.read(cloudflareSyncProvider).lastSyncCursor,
        '2026-12-30T15:00:01.000Z');

    // Ganti ke akun/Worker teman -> cursor reset & barang lokal di-mark unsynced
    await notifier.saveConfig(
      workerUrl: 'https://server-teman.workers.dev',
      apiToken: 'tok-teman',
      storeId: 'default',
    );

    final stateAfterSwitch = container.read(cloudflareSyncProvider);
    expect(stateAfterSwitch.lastSyncCursor, isNull);
    expect(stateAfterSwitch.lastSyncTime, isNull);
    expect(await db.getUnsyncedBarang(), hasLength(1));
  });

  testWidgets(
      'SystemSettingsScreen dapat setup Cloudflare D1 dan InventoryScreen menampilkan ikon quick sync saat terhubung',
      (tester) async {
    final db = AppDatabase(NativeDatabase.memory());

    final mockClient = MockClient((request) async {
      if (request.url.path == '/health') {
        return http.Response(
          jsonEncode({'ok': true, 'database': 'kasir-kulo-db'}),
          200,
        );
      }
      if (request.url.path == '/sync/push') {
        return http.Response(
          jsonEncode({
            'ok': true,
            'serverTime': '2026-12-30T15:20:00.000Z',
            'ack': {},
          }),
          200,
        );
      }
      if (request.url.path == '/sync/pull') {
        return http.Response(
          jsonEncode({
            'ok': true,
            'serverTime': '2026-12-30T15:20:01.000Z',
            'kategori': [],
            'barang': [],
            'transaksi': [],
          }),
          200,
        );
      }
      return http.Response('Not found', 404);
    });

    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        inventoryProvider.overrideWith(_EmptyInventory.new),
        categoryListProvider.overrideWith(_EmptyCategoryList.new),
        cloudflareSyncServiceProvider
            .overrideWithValue(CloudflareSyncService(client: mockClient)),
      ],
    );

    // 1. Sebelum dikonfigurasi, InventoryScreen tidak menampilkan ikon Sync Cloudflare.
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: InventoryScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip('Sync Cloudflare D1'), findsNothing);

    // 2. Buka SystemSettingsScreen -> tap Sinkronisasi Cloudflare D1.
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: SystemSettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final cfTile = find.byKey(const ValueKey('systemCloudflareSyncTile'));
    await tester.ensureVisible(cfTile);
    await tester.pumpAndSettle();
    await tester.tap(cfTile);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('cloudflareUrlField')),
      'https://kasir-kulo-sync.test.workers.dev',
    );
    await tester.enterText(
      find.byKey(const ValueKey('cloudflareTokenField')),
      'token-rahasia-123',
    );

    // Tes koneksi
    await tester.tap(find.byKey(const ValueKey('cloudflareTestButton')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Terhubung ke Cloudflare D1'), findsOneWidget);

    // Simpan & Sinkronkan
    await tester.tap(find.byKey(const ValueKey('cloudflareSaveSyncButton')));
    await tester.pumpAndSettle();

    expect(find.textContaining('Terhubung · Terakhir:'), findsOneWidget);

    // 3. InventoryScreen sekarang menampilkan ikon Sync Cloudflare.
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: InventoryScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip('Sync Cloudflare D1'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    container.dispose();
    await db.close();
  });

  test(
      'StoreProfile tersinkron 2-arah ke Cloudflare D1 sementara ukuranKertas tetap per perangkat',
      () async {
    // --- Perangkat 1: ubah informasi toko & ukuran kertas 80mm ---
    SharedPreferences.setMockInitialValues({});
    final db1 = AppDatabase(NativeDatabase.memory());
    addTearDown(db1.close);

    final container1 = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db1)],
    );
    addTearDown(container1.dispose);

    final notifier1 = container1.read(storeSettingsNotifierProvider.notifier);
    await notifier1.ensureLoaded();
    notifier1.updateSettings(
      namaToko: 'Warung Nusantara',
      alamat: 'Jl. Diponegoro 10',
      telepon: '0811-2233-4455',
      pesanFooter: 'Sampai jumpa lagi!',
      tampilkanNamaKasir: false,
      ukuranKertas: '80mm',
    );
    await Future<void>.delayed(const Duration(milliseconds: 50));

    final stored1 = await db1.getStoreProfile();
    expect(stored1, isNotNull);
    expect(stored1!.namaToko, 'Warung Nusantara');
    expect(stored1.isSynced, isFalse);

    Map<String, dynamic>? pushedStoreProfile;
    final mockClient1 = MockClient((request) async {
      if (request.url.path == '/sync/push') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        if (body['storeProfile'] is Map<String, dynamic>) {
          pushedStoreProfile = body['storeProfile'] as Map<String, dynamic>;
        }
        return http.Response(
          jsonEncode({
            'ok': true,
            'serverTime': '2027-01-02T01:00:00.000Z',
            'ack': {
              'storeProfileSynced': body['storeProfile'] != null,
              'kategoriSyncIds': <String>[],
              'barangSyncIds': <String>[],
              'deletedBarangSyncIds': <String>[],
              'transaksiSyncIds': <String>[],
            },
          }),
          200,
        );
      }
      if (request.url.path == '/sync/pull') {
        return http.Response(
          jsonEncode({
            'ok': true,
            'serverTime': '2027-01-02T01:00:01.000Z',
            'storeProfile': null,
            'kategori': [],
            'barang': [],
            'transaksi': [],
          }),
          200,
        );
      }
      return http.Response('Not found', 404);
    });

    final syncRes1 = await CloudflareSyncService(client: mockClient1).performSync(
      workerUrl: 'https://kasir-kulo-sync.test.workers.dev',
      apiToken: 'token-123',
      storeId: 'toko-a',
      db: db1,
    );
    expect(syncRes1.success, isTrue);
    expect(syncRes1.pushedStoreProfile, isTrue);
    expect(pushedStoreProfile?['namaToko'], 'Warung Nusantara');
    expect(pushedStoreProfile?.containsKey('ukuranKertas'), isFalse);
    expect((await db1.getStoreProfile())!.isSynced, isTrue);

    // Ubah ukuranKertas saja di Perangkat 1 -> tidak menandai StoreProfile unsynced.
    notifier1.updateSettings(ukuranKertas: '58mm');
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect((await db1.getStoreProfile())!.isSynced, isTrue);

    // --- Perangkat 2 (fresh install, kertas 58mm): pull profil toko dari D1 ---
    SharedPreferences.setMockInitialValues({'ukuranKertas': '58mm'});
    final db2 = AppDatabase(NativeDatabase.memory());
    addTearDown(db2.close);

    final container2 = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db2)],
    );
    addTearDown(container2.dispose);

    final notifier2 = container2.read(storeSettingsNotifierProvider.notifier);
    await notifier2.ensureLoaded();
    // Fresh device belum menulis baris ke DB agar tidak menimpa server.
    expect(await db2.getStoreProfile(), isNull);

    final mockClient2 = MockClient((request) async {
      if (request.url.path == '/sync/push') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['storeProfile'], isNull);
        return http.Response(
          jsonEncode({
            'ok': true,
            'serverTime': '2027-01-02T01:05:00.000Z',
            'ack': {'storeProfileSynced': false},
          }),
          200,
        );
      }
      if (request.url.path == '/sync/pull') {
        return http.Response(
          jsonEncode({
            'ok': true,
            'serverTime': '2027-01-02T01:05:01.000Z',
            'storeProfile': pushedStoreProfile,
            'kategori': [],
            'barang': [],
            'transaksi': [],
          }),
          200,
        );
      }
      return http.Response('Not found', 404);
    });

    final syncRes2 = await CloudflareSyncService(client: mockClient2).performSync(
      workerUrl: 'https://kasir-kulo-sync.test.workers.dev',
      apiToken: 'token-123',
      storeId: 'toko-a',
      db: db2,
    );
    expect(syncRes2.success, isTrue);
    expect(syncRes2.pulledStoreProfile, isTrue);

    await Future<void>.delayed(const Duration(milliseconds: 50));
    final state2 = container2.read(storeSettingsNotifierProvider);
    expect(state2.namaToko, 'Warung Nusantara');
    expect(state2.alamat, 'Jl. Diponegoro 10');
    expect(state2.telepon, '0811-2233-4455');
    expect(state2.pesanFooter, 'Sampai jumpa lagi!');
    expect(state2.tampilkanNamaKasir, isFalse);
    // ukuranKertas tetap 58mm milik Perangkat 2.
    expect(state2.ukuranKertas, '58mm');
  });
}

class _EmptyInventory extends Inventory {
  @override
  Stream<List<BarangData>> build() => Stream.value(const []);
}

class _EmptyCategoryList extends CategoryList {
  @override
  Stream<List<KategoriData>> build() => Stream.value(const [
        KategoriData(id: 1, nama: 'Umum'),
      ]);
}
