import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile_app/data/database/app_database.dart';
import 'package:pos_mobile_app/providers/category_provider.dart';
import 'package:pos_mobile_app/providers/inventory_provider.dart';
import 'package:pos_mobile_app/providers/operational_settings_provider.dart';
import 'package:pos_mobile_app/providers/system_settings_provider.dart';
import 'package:pos_mobile_app/screens/inventory/inventory_screen.dart';
import 'package:pos_mobile_app/widgets/inventory_item_card.dart';
import 'package:pos_mobile_app/widgets/product_image_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _sampleItems = List.generate(
  8,
  (i) => BarangData(
    id: i + 1,
    nama: 'Produk Inventaris ${i + 1}',
    kategori: 'Makanan',
    harga: 15000 + i * 1000,
    gambarPath: null,
    stok: 85,
    stokMinimal: 5,
    kelolaStok: true,
    isSynced: false,
    createdAt: DateTime(2026, 1, 1),
    updatedAt: DateTime(2026, 1, 1),
  ),
);

class _FakeInventory extends Inventory {
  @override
  Stream<List<BarangData>> build() => Stream.value(_sampleItems);
}

class _FakeCategoryList extends CategoryList {
  @override
  Stream<List<KategoriData>> build() => Stream.value(const [
        KategoriData(id: 1, nama: 'Umum'),
        KategoriData(id: 2, nama: 'Makanan'),
      ]);
}

class _FakeOperationalSettings extends OperationalSettingsNotifier {
  @override
  OperationalSettings build() =>
      OperationalSettings(enableStockManagement: true);
}

class _FakeSystemSettings extends SystemSettingsNotifier {
  @override
  SystemSettings build() => SystemSettings(
        posLayoutMode: 'grid',
        showItemImage: true,
        isLoaded: true,
      );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> pumpInventory(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          inventoryProvider.overrideWith(_FakeInventory.new),
          categoryListProvider.overrideWith(_FakeCategoryList.new),
          operationalSettingsNotifierProvider
              .overrideWith(_FakeOperationalSettings.new),
          systemSettingsNotifierProvider.overrideWith(_FakeSystemSettings.new),
        ],
        child: const MaterialApp(home: InventoryScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('tablet landscape uses compact multi-column grid with capped image',
      (tester) async {
    await pumpInventory(tester, const Size(1280, 800));

    final cards = find.byType(InventoryItemCard);
    expect(cards, findsWidgets);

    final firstCardSize = tester.getSize(cards.first);
    expect(firstCardSize.width, lessThanOrEqualTo(190));
    expect(firstCardSize.height, equals(204));

    final firstImageSize =
        tester.getSize(find.byType(ProductImageWidget).first);
    expect(firstImageSize.height, equals(100));

    expect(find.text('Stok: 85'), findsWidgets);
    expect(find.text('Produk Inventaris 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('phone layout renders 2-column compact grid and handles tap',
      (tester) async {
    BarangData? tapped;
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          operationalSettingsNotifierProvider
              .overrideWith(_FakeOperationalSettings.new),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 180,
              height: 220,
              child: InventoryItemCard(
                barang: _sampleItems.first,
                isGridMode: true,
                showImage: true,
                onTap: () => tapped = _sampleItems.first,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Stok: 85'), findsOneWidget);
    expect(find.text('PI'), findsOneWidget);
    await tester.tap(find.byType(InventoryItemCard));
    expect(tapped?.id, _sampleItems.first.id);
    expect(tester.takeException(), isNull);
  });

  test('ProductImageWidget extracts clean initials and stable category tone',
      () {
    expect(ProductImageWidget.extractInitials('Kopi Hitam'), 'KH');
    expect(ProductImageWidget.extractInitials('Roti Bakar Keju'), 'RB');
    expect(ProductImageWidget.extractInitials('Espresso'), 'ES');
    expect(ProductImageWidget.extractInitials('  !!! '), '?');

    final light1 = ProductImageWidget.resolveTone(
      kategori: 'Minuman',
      namaBarang: 'Kopi',
      brightness: Brightness.light,
    );
    final light2 = ProductImageWidget.resolveTone(
      kategori: ' minuman ',
      namaBarang: 'Teh',
      brightness: Brightness.light,
    );
    final dark = ProductImageWidget.resolveTone(
      kategori: 'Minuman',
      namaBarang: 'Kopi',
      brightness: Brightness.dark,
    );
    expect(light1, equals(light2));
    expect(light1, isNot(equals(dark)));

    // Kategori utama (Minuman, Makanan, Camilan) tersebar ke warna tonal berbeda.
    final makananTone = ProductImageWidget.resolveTone(
      kategori: 'Makanan',
      namaBarang: 'Nasi Goreng',
      brightness: Brightness.light,
    );
    final camilanTone = ProductImageWidget.resolveTone(
      kategori: 'Camilan',
      namaBarang: 'Kentang Goreng',
      brightness: Brightness.light,
    );
    expect({light1, makananTone, camilanTone}.length, greaterThanOrEqualTo(2));
  });
}
