import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile_app/core/layout/cashier_breakpoints.dart';
import 'package:pos_mobile_app/data/database/app_database.dart';
import 'package:pos_mobile_app/providers/cart_provider.dart';
import 'package:pos_mobile_app/providers/category_provider.dart';
import 'package:pos_mobile_app/providers/inventory_provider.dart';
import 'package:pos_mobile_app/providers/operational_settings_provider.dart';
import 'package:pos_mobile_app/providers/system_settings_provider.dart';
import 'package:pos_mobile_app/screens/cashier/widgets/cashier_catalog_pane.dart';
import 'package:pos_mobile_app/screens/inventory/inventory_form_screen.dart';
import 'package:pos_mobile_app/screens/inventory/inventory_screen.dart';
import 'package:pos_mobile_app/screens/pos/pos_screen.dart';
import 'package:pos_mobile_app/screens/pos/widgets/cart_bottom_sheet.dart';
import 'package:pos_mobile_app/screens/profile/store_settings_screen.dart';
import 'package:pos_mobile_app/screens/profile/system_settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _testItems = [
  BarangData(
    id: 1,
    nama: 'Es Kopi Susu',
    kategori: 'Minuman',
    harga: 18000,
    gambarPath: null,
    stok: 0,
    stokMinimal: 5,
    kelolaStok: true,
    isSynced: true,
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  ),
  BarangData(
    id: 2,
    nama: 'Teh Tarik',
    kategori: 'Minuman',
    harga: 12000,
    gambarPath: null,
    stok: 14,
    stokMinimal: 5,
    kelolaStok: true,
    isSynced: true,
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  ),
  BarangData(
    id: 3,
    nama: 'Jasa Bungkus',
    kategori: 'Lainnya',
    harga: 5000,
    gambarPath: null,
    stok: 0,
    stokMinimal: 0,
    kelolaStok: false,
    isSynced: true,
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  ),
];

class _FakeInventory extends Inventory {
  @override
  Stream<List<BarangData>> build() => Stream.value(_testItems);
}

class _FakeCategoryList extends CategoryList {
  @override
  Stream<List<KategoriData>> build() => Stream.value(const [
        KategoriData(id: 1, nama: 'Umum'),
        KategoriData(id: 2, nama: 'Minuman'),
        KategoriData(id: 3, nama: 'Lainnya'),
      ]);
}

class _StrictOperationalSettings extends OperationalSettingsNotifier {
  @override
  OperationalSettings build() => OperationalSettings(
        enableStockManagement: true,
        allowZeroStockSales: false,
      );
}

class _StaticSystemSettings extends SystemSettingsNotifier {
  final bool showStock;

  _StaticSystemSettings({this.showStock = false});

  @override
  SystemSettings build() => SystemSettings(
        showStockInPos: showStock,
        cashierModePromptDismissed: true,
        isLoaded: true,
      );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
      'tampilan stok di kasir opsional lewat pengaturan dan SearchBar punya tombol clear',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final container = ProviderContainer(
      overrides: [
        inventoryProvider.overrideWith(_FakeInventory.new),
        categoryListProvider.overrideWith(_FakeCategoryList.new),
        operationalSettingsNotifierProvider
            .overrideWith(_StrictOperationalSettings.new),
      ],
    );
    addTearDown(container.dispose);

    // Default (showStockInPos = false): badge stok tidak muncul di POS.
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: PosScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Habis'), findsNothing);
    expect(find.text('Stok: 14'), findsNothing);

    // Aktifkan lewat SystemSettingsScreen -> Tampilkan Stok di Kasir.
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: SystemSettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final stockToggle = find.byKey(const ValueKey('systemShowStockInPosSwitch'));
    await tester.ensureVisible(stockToggle);
    await tester.tap(stockToggle);
    await tester.pumpAndSettle();
    expect(container.read(systemSettingsNotifierProvider).showStockInPos, isTrue);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('showStockInPos'), isTrue);

    // Kembali ke POS -> badge Habis & Stok: 14 muncul, kelolaStok=false tetap tanpa badge.
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: PosScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Habis'), findsOneWidget);
    expect(find.text('Stok: 14'), findsOneWidget);
    expect(find.byKey(const ValueKey('posSearchClearButton')), findsNothing);

    await tester.enterText(find.byType(SearchBar), 'Teh');
    await tester.pumpAndSettle();
    expect(find.text('Teh Tarik'), findsOneWidget);
    expect(find.text('Es Kopi Susu'), findsNothing);
    expect(find.byKey(const ValueKey('posSearchClearButton')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('posSearchClearButton')));
    await tester.pumpAndSettle();
    expect(container.read(posSearchQueryProvider), isEmpty);
    expect(find.text('Es Kopi Susu'), findsOneWidget);
  });

  testWidgets('CashierCatalogPane dan InventoryScreen punya tombol clear SearchBar',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final container = ProviderContainer(
      overrides: [
        inventoryProvider.overrideWith(_FakeInventory.new),
        categoryListProvider.overrideWith(_FakeCategoryList.new),
        operationalSettingsNotifierProvider
            .overrideWith(_StrictOperationalSettings.new),
        systemSettingsNotifierProvider
            .overrideWith(() => _StaticSystemSettings(showStock: true)),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: Scaffold(body: CashierCatalogPane(layout: CashierLayout.tablet)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Habis'), findsOneWidget);
    await tester.enterText(find.byType(SearchBar), 'Kopi');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('cashierSearchClearButton')));
    await tester.pumpAndSettle();
    expect(container.read(posSearchQueryProvider), isEmpty);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: InventoryScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(SearchBar), 'Bungkus');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('inventorySearchClearButton')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('inventorySearchClearButton')));
    await tester.pumpAndSettle();
    expect(container.read(inventorySearchQueryProvider), isEmpty);
  });

  testWidgets('CartBottomSheet menampilkan inline error dan target sentuh >= 44dp',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final container = ProviderContainer(
      overrides: [
        operationalSettingsNotifierProvider
            .overrideWith(_StrictOperationalSettings.new),
      ],
    );
    addTearDown(container.dispose);
    container.read(cartProvider.notifier).addItem(_testItems[1]);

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

    // Target sentuh chip nominal cepat >= 44dp
    final chipRect =
        tester.getRect(find.byKey(const ValueKey('quickAmount_Uang pas')));
    expect(chipRect.height, greaterThanOrEqualTo(44));

    // Tap Selesaikan Transaksi tanpa isi nominal -> muncul inline error di dalam modal
    await tester.tap(find.text('Selesaikan Transaksi'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('checkoutInlineError')), findsOneWidget);
    expect(
      find.text('Masukkan nominal uang yang dibayar terlebih dahulu.'),
      findsOneWidget,
    );

    // Tap Uang pas -> inline error langsung hilang
    await tester.tap(find.byKey(const ValueKey('quickAmount_Uang pas')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('checkoutInlineError')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'InventoryFormScreen mendukung format ribuan, switch Kelola Stok, dan pemilih Kamera/Galeri',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          categoryListProvider.overrideWith(_FakeCategoryList.new),
        ],
        child: const MaterialApp(home: InventoryFormScreen()),
      ),
    );
    await tester.pumpAndSettle();

    // Format ribuan pada field harga
    final priceField = find.byKey(const ValueKey('inventoryPriceField'));
    await tester.enterText(priceField, '25000');
    await tester.pumpAndSettle();
    expect(find.text('25.000'), findsOneWidget);

    // Switch Kelola Stok menyembunyikan field stok saat dimatikan
    expect(find.byKey(const ValueKey('inventoryStokField')), findsOneWidget);
    final stockSwitch = find.byKey(const ValueKey('inventoryKelolaStokSwitch'));
    await tester.ensureVisible(stockSwitch);
    await tester.tap(stockSwitch);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('inventoryStokField')), findsNothing);

    // Ketuk Tambah Foto membuka pemilih Kamera / Galeri
    final photoTrigger = find.text('Tambah Foto');
    await tester.ensureVisible(photoTrigger);
    await tester.tap(photoTrigger);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('imageSourceCamera')), findsOneWidget);
    expect(find.byKey(const ValueKey('imageSourceGallery')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('StoreSettingsScreen menampilkan info auto-save tanpa tombol simpan palsu',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: StoreSettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('storeAutoSaveNotice')), findsOneWidget);
    expect(find.text('Simpan Pengaturan'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
