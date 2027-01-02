import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pos_mobile_app/data/database/app_database.dart';
import 'package:pos_mobile_app/providers/cart_provider.dart';
import 'package:pos_mobile_app/providers/database_provider.dart';
import 'package:pos_mobile_app/providers/held_orders_provider.dart';
import 'package:pos_mobile_app/providers/history_provider.dart';
import 'package:pos_mobile_app/providers/operational_settings_provider.dart';
import 'package:pos_mobile_app/providers/owner_pin_provider.dart';
import 'package:pos_mobile_app/providers/store_settings_provider.dart';
import 'package:pos_mobile_app/screens/pos/widgets/cart_bottom_sheet.dart';
import 'package:pos_mobile_app/screens/profile/operational_settings_screen.dart';
import 'package:pos_mobile_app/services/printer/receipt_builder.dart';
import 'package:pos_mobile_app/services/receipt_image_service.dart';
import 'package:pos_mobile_app/services/secure_storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:sqlite3/sqlite3.dart' as sqlite;

class _InMemorySecureStorage extends SecureStorageService {
  final Map<String, String> data = {};

  @override
  Future<String?> read(String key) async => data[key];

  @override
  Future<void> write(String key, String value) async => data[key] = value;

  @override
  Future<void> delete(String key) async => data.remove(key);
}

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('migrasi v8 -> v9 menambah hargaModal, diskon, catatan, dan quickAdjustStock mencatat delta',
      () async {
    final dir = await Directory.systemTemp.createTemp('pos_v8_migration_');
    addTearDown(() => dir.delete(recursive: true));
    final file = File(p.join(dir.path, 'legacy_v8.sqlite'));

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
      CREATE TABLE deleted_kategori (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        kategori_id INTEGER NOT NULL,
        sync_id TEXT NULL,
        deleted_at INTEGER NOT NULL DEFAULT (strftime('%s', CURRENT_TIMESTAMP))
      );
      CREATE TABLE pending_stock_deltas (
        barang_sync_id TEXT NOT NULL PRIMARY KEY,
        delta INTEGER NOT NULL,
        delta_id TEXT NOT NULL,
        updated_at INTEGER NOT NULL DEFAULT (strftime('%s', CURRENT_TIMESTAMP))
      );
      INSERT INTO barang (id, nama, kategori, harga, stok, is_synced, sync_id)
        VALUES (1, 'Kopi Hitam', 'Minuman', 10000, 5, 1, 'sync-kopi');
      PRAGMA user_version = 8;
    ''');
    raw.dispose();

    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);

    // Quick restock +10 -> stok jadi 15 dan pending delta +10.
    final nextStok = await db.quickAdjustStock(1, 10);
    expect(nextStok, 15);
    final deltas = await db.getPendingStockDeltas();
    expect(deltas['sync-kopi']?.delta, 10);

    // Simpan transaksi dengan diskon, catatan, dan snapshot HPP.
    final trxId = await db.simpanTransaksi(
      totalHarga: 18000,
      subtotal: 20000,
      diskon: 2000,
      pajak: 0,
      persentasePajak: 0,
      metodePembayaran: 'tunai',
      nominalBayar: 20000,
      kembalian: 2000,
      namaKasir: 'Budi',
      catatan: 'Gula sedikit',
      rincianKeranjang: const [
        DetailTransaksiCompanion(
          idBarang: Value(1),
          namaBarang: Value('Kopi Hitam'),
          kuantitas: Value(2),
          hargaSatuan: Value(10000),
          hargaModal: Value(6000),
          subtotal: Value(20000),
        ),
      ],
    );

    final trx = (await db.getTransaksiById(trxId))!;
    expect(trx.diskon, 2000);
    expect(trx.catatan, 'Gula sedikit');

    final details = await db.getDetailTransaksi(trxId);
    expect(details.single.detail.hargaModal, 6000);

    // Laba kotor: (10000 - 6000) * 2 - diskon 2000 = 6000.
    final container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);
    container.read(historyDateFilterProvider.notifier).setFilter(DateFilter.all);
    await container.read(transactionsStreamProvider.future);
    final profit = await container.read(filteredGrossProfitProvider.future);
    expect(profit?.grossProfit, 6000);
    expect(profit?.hppItemsCount, 2);

    // Struk thermal ESC/POS memuat Diskon & Catatan.
    final escBytes = buildReceiptBytes(
      ReceiptData.fromStoredTransaction(
        id: trx.id,
        tanggal: trx.tanggalTransaksi,
        totalHarga: trx.totalHarga,
        subtotal: trx.subtotal,
        diskon: trx.diskon,
        pajak: trx.pajak,
        metodePembayaran: trx.metodePembayaran,
        nominalBayar: trx.nominalBayar,
        kembalian: trx.kembalian,
        catatan: trx.catatan,
        items: const [
          ReceiptItem(
            nama: 'Kopi Hitam',
            kuantitas: 2,
            hargaSatuan: 10000,
            subtotal: 20000,
          ),
        ],
        namaToko: 'Kasir Kulo',
      ),
    );
    final decodedEsc = latin1.decode(escBytes);
    expect(decodedEsc, contains('Diskon'));
    expect(decodedEsc, contains('Catatan: Gula sedikit'));

    // Struk digital PNG valid (signature 89 50 4E 47 0D 0A 1A 0A) & MIME image/png.
    String? sharedMime;
    String? sharedPath;
    final imageService = ReceiptImageService(
      tempDirOverride: () async => dir,
      shareOverride: ({
        required filePath,
        required mimeType,
        required subject,
        required chooserTitle,
        required text,
      }) async {
        sharedPath = filePath;
        sharedMime = mimeType;
      },
    );
    final pngBytes = await imageService.buildReceiptPng(
      trx: trx,
      details: details,
      store: StoreSettings(namaToko: 'Kasir Kulo'),
    );
    expect(pngBytes.take(8).toList(), [137, 80, 78, 71, 13, 10, 26, 10]);

    final fileName = await imageService.shareReceiptImage(
      db: db,
      transactionId: trx.id,
      store: StoreSettings(namaToko: 'Kasir Kulo'),
    );
    expect(fileName, endsWith('.png'));
    expect(sharedMime, 'image/png');
    expect(sharedPath, isNotNull);
    expect(await File(sharedPath!).exists(), isTrue);
  });

  test('HeldOrdersNotifier menahan, memulihkan, dan menghapus pesanan', () async {
    final notifier = HeldOrdersNotifier();
    final sampleBarang = BarangData(
      id: 7,
      nama: 'Es Teh',
      kategori: 'Minuman',
      harga: 5000,
      stok: 20,
      stokMinimal: 5,
      kelolaStok: true,
      isSynced: true,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );

    final held = await notifier.holdCart(
      [CartItem(barang: sampleBarang, kuantitas: 3)],
      label: 'Meja 2',
    );
    expect(notifier.state, hasLength(1));
    expect(held.label, 'Meja 2');
    expect(held.subtotal, 15000);

    final taken = notifier.takeOrder(held.id);
    expect(taken?.items.single.nama, 'Es Teh');
    expect(notifier.state, isEmpty);
  });

  test('OwnerPinNotifier menyimpan, memverifikasi, dan menghapus PIN di secure storage',
      () async {
    final secure = _InMemorySecureStorage();
    final container = ProviderContainer(
      overrides: [secureStorageServiceProvider.overrideWithValue(secure)],
    );
    addTearDown(container.dispose);

    final notifier = container.read(ownerPinProvider.notifier);
    expect(container.read(ownerPinProvider).isEnabled, isFalse);

    await notifier.setPin('1234');
    expect(container.read(ownerPinProvider).isEnabled, isTrue);
    expect(notifier.verify('1234'), isTrue);
    expect(notifier.verify('9999'), isFalse);

    await notifier.clearPin();
    expect(container.read(ownerPinProvider).isEnabled, isFalse);
  });

  testWidgets(
      'OperationalSettingsScreen menyimpan toggle Tampilkan Estimasi Laba Kotor',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: OperationalSettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final toggle =
        find.byKey(const ValueKey('operationalShowGrossProfitSwitch'));
    await tester.scrollUntilVisible(toggle, 200);
    expect(tester.widget<SwitchListTile>(toggle).value, isTrue);

    await tester.tap(toggle);
    await tester.pumpAndSettle();

    expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('showGrossProfit'), isFalse);

    final discountToggle =
        find.byKey(const ValueKey('operationalEnableDiscountSwitch'));
    await tester.scrollUntilVisible(discountToggle, -200);
    expect(tester.widget<SwitchListTile>(discountToggle).value, isTrue);

    await tester.tap(discountToggle);
    await tester.pumpAndSettle();

    expect(tester.widget<SwitchListTile>(discountToggle).value, isFalse);
    expect(prefs.getBool('enableDiscount'), isFalse);
  });

  testWidgets(
      'CartBottomSheet menampilkan Diskon tetap aktif saat keyboard terbuka dan menyembunyikannya jika nonaktif',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(cartProvider.notifier).addItem(
          BarangData(
            id: 1,
            nama: 'Kopi Susu',
            kategori: 'Minuman',
            harga: 25000,
            stok: 10,
            stokMinimal: 2,
            kelolaStok: true,
            isSynced: true,
            createdAt: DateTime(2026),
            updatedAt: DateTime(2026),
          ),
        );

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

    // Tombol Diskon & Catatan langsung terlihat di header Total Pembayaran.
    await tester.tap(find.byKey(const ValueKey('toggleCheckoutExtras')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('checkoutDiskonField')), findsOneWidget);

    // Simulasi fokus & keyboard terbuka — field Diskon tidak boleh menghilang.
    final diskonInput = find.descendant(
      of: find.byKey(const ValueKey('checkoutDiskonField')),
      matching: find.byType(TextField),
    );
    await tester.tap(diskonInput);
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('checkoutDiskonField')), findsOneWidget);
    await tester.enterText(diskonInput, '5000');
    await tester.pumpAndSettle();
    expect(find.text('Rp 20.000'), findsOneWidget);

    // Matikan diskon di OperationalSettings -> field diskon hilang dan total kembali 25.000.
    container
        .read(operationalSettingsNotifierProvider.notifier)
        .updateSettings(enableDiscount: false);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('checkoutDiskonField')), findsNothing);
    expect(find.text('Rp 25.000'), findsAtLeastNWidgets(1));
  });
}
