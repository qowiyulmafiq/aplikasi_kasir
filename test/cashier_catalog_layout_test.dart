import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:pos_mobile_app/core/layout/cashier_breakpoints.dart';
import 'package:pos_mobile_app/data/database/app_database.dart';
import 'package:pos_mobile_app/providers/cart_provider.dart';
import 'package:pos_mobile_app/providers/category_provider.dart';
import 'package:pos_mobile_app/providers/inventory_provider.dart';
import 'package:pos_mobile_app/providers/system_settings_provider.dart';
import 'package:pos_mobile_app/screens/cashier/widgets/cashier_catalog_pane.dart';
import 'package:pos_mobile_app/widgets/product_image_widget.dart';

class _FakeInventory extends Inventory {
  final List<BarangData> items;

  _FakeInventory(this.items);

  @override
  Stream<List<BarangData>> build() => Stream.value(items);
}

class _FakeCategoryList extends CategoryList {
  @override
  Stream<List<KategoriData>> build() => Stream.value(const []);
}

BarangData _barang(int id) => BarangData(
      id: id,
      nama: id == 12
          ? 'Produk Dengan Nama Sangat Panjang Untuk Uji Overflow'
          : 'Barang $id',
      kategori: 'Umum',
      harga: 10000 * id,
      stok: 100,
      stokMinimal: 5,
      kelolaStok: true,
      isSynced: true,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );

Future<void> _pumpCatalog(
  WidgetTester tester,
  Size size,
  CashierLayout layout,
) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        inventoryProvider
            .overrideWith(() => _FakeInventory(List.generate(12, _barang))),
        categoryListProvider.overrideWith(_FakeCategoryList.new),
      ],
      child: MaterialApp(
        home: Scaffold(body: CashierCatalogPane(layout: layout)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

class _FakeSystemSettings extends SystemSettingsNotifier {
  final bool showImage;

  _FakeSystemSettings(this.showImage);

  @override
  SystemSettings build() => SystemSettings(
        showItemImage: showImage,
        isLoaded: true,
      );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  const cases = [
    (Size(640, 360), CashierLayout.compactLandscape, 96.0),
    (Size(800, 360), CashierLayout.compactLandscape, 96.0),
    (Size(1280, 800), CashierLayout.tablet, 204.0),
  ];

  for (final (size, layout, cardHeight) in cases) {
    testWidgets('catalog fits ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
      await _pumpCatalog(tester, size, layout);

      expect(tester.takeException(), isNull);
      expect(find.text('Barang 1'), findsWidgets);
      final firstCardSize = tester.getSize(find.byType(Card).first);
      expect(firstCardSize.height, cardHeight);
      if (layout == CashierLayout.tablet) {
        expect(firstCardSize.width, lessThanOrEqualTo(190));
        expect(
          tester.getSize(find.byType(ProductImageWidget).first).height,
          100.0,
        );
      }

      final headerHeight = tester
          .getSize(find.byKey(const ValueKey('cashierCatalogHeader')))
          .height;
      expect(headerHeight, lessThanOrEqualTo(56));
      expect(headerHeight, lessThanOrEqualTo(size.height * 0.25));
    });
  }

  testWidgets('tablet uses compact card height when showItemImage is false',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          inventoryProvider
              .overrideWith(() => _FakeInventory(List.generate(12, _barang))),
          categoryListProvider.overrideWith(_FakeCategoryList.new),
          systemSettingsNotifierProvider
              .overrideWith(() => _FakeSystemSettings(false)),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: CashierCatalogPane(layout: CashierLayout.tablet),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(ProductImageWidget), findsNothing);
    expect(tester.getSize(find.byType(Card).first).height, 108.0);
  });

  testWidgets('qty badge does not swallow taps on the tablet vertical card',
      (tester) async {
    final container = ProviderContainer(
      overrides: [
        inventoryProvider
            .overrideWith(() => _FakeInventory(List.generate(12, _barang))),
        categoryListProvider.overrideWith(_FakeCategoryList.new),
      ],
    );
    addTearDown(container.dispose);

    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: Scaffold(
            body: CashierCatalogPane(layout: CashierLayout.tablet),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(Card).first);
    await tester.pumpAndSettle();
    expect(container.read(cartProvider).first.kuantitas, 1);

    await tester.tapAt(tester.getCenter(find.text('1')));
    await tester.pumpAndSettle();

    expect(container.read(cartProvider).first.kuantitas, 2);
  });

  testWidgets('qty badge does not swallow taps on the card', (tester) async {
    final container = ProviderContainer(
      overrides: [
        inventoryProvider
            .overrideWith(() => _FakeInventory(List.generate(12, _barang))),
        categoryListProvider.overrideWith(_FakeCategoryList.new),
      ],
    );
    addTearDown(container.dispose);

    tester.view.physicalSize = const Size(640, 360);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: Scaffold(
            body: CashierCatalogPane(layout: CashierLayout.compactLandscape),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(Card).first);
    await tester.pumpAndSettle();
    expect(container.read(cartProvider).first.kuantitas, 1);

    // The badge is painted on top of the card's top-right corner; tapping it
    // must still reach the card's InkWell and add another unit.
    await tester.tapAt(tester.getCenter(find.text('1')));
    await tester.pumpAndSettle();

    expect(container.read(cartProvider).first.kuantitas, 2);
  });
}
