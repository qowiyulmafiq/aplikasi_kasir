import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile_app/data/database/app_database.dart';
import 'package:pos_mobile_app/providers/cart_provider.dart';
import 'package:pos_mobile_app/providers/category_provider.dart';
import 'package:pos_mobile_app/providers/inventory_provider.dart';
import 'package:pos_mobile_app/providers/operational_settings_provider.dart';
import 'package:pos_mobile_app/providers/system_settings_provider.dart';
import 'package:pos_mobile_app/screens/cashier/widgets/cashier_order_pane.dart';
import 'package:pos_mobile_app/screens/pos/pos_screen.dart';
import 'package:pos_mobile_app/widgets/product_grid_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _sampleItems = List.generate(
  6,
  (i) => BarangData(
    id: i + 1,
    nama: 'Kopi ${i + 1}',
    kategori: 'Minuman',
    harga: 12000 + i * 2000,
    gambarPath: null,
    stok: 50,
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
        KategoriData(id: 1, nama: 'Minuman'),
      ]);
}

class _FakeOperationalSettings extends OperationalSettingsNotifier {
  @override
  OperationalSettings build() => OperationalSettings();
}

class _FakeSystemSettings extends SystemSettingsNotifier {
  final String layoutMode;

  _FakeSystemSettings({this.layoutMode = 'grid'});

  @override
  SystemSettings build() => SystemSettings(
        posLayoutMode: layoutMode,
        showItemImage: true,
        cashierMode: false,
        cashierModePromptDismissed: true,
        isLoaded: true,
      );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<ProviderContainer> pumpPos(
    WidgetTester tester, {
    required Size size,
    String layoutMode = 'grid',
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final container = ProviderContainer(
      overrides: [
        inventoryProvider.overrideWith(_FakeInventory.new),
        categoryListProvider.overrideWith(_FakeCategoryList.new),
        operationalSettingsNotifierProvider
            .overrideWith(_FakeOperationalSettings.new),
        systemSettingsNotifierProvider
            .overrideWith(() => _FakeSystemSettings(layoutMode: layoutMode)),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: PosScreen()),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets(
      'tablet (>=800dp) renders split-pane with CashierOrderPane, adaptive grid, and Mode Fokus',
      (tester) async {
    final container = await pumpPos(
      tester,
      size: const Size(1280, 800),
      // Even when user previously set list mode, tablet forces adaptive grid.
      layoutMode: 'list',
    );

    expect(find.byType(CashierOrderPane), findsOneWidget);
    expect(find.byType(ProductGridCard), findsWidgets);
    expect(find.byIcon(Icons.open_in_full), findsOneWidget);
    expect(find.text('Mode Fokus'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byIcon(Icons.shopping_cart_outlined),
      ),
      findsNothing,
    );
    expect(find.text('Lihat Keranjang'), findsNothing);

    await tester.tap(find.byType(ProductGridCard).first);
    await tester.pumpAndSettle();

    expect(container.read(cartProvider).first.kuantitas, 1);
    expect(find.text('Pesanan (1)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('phone (<800dp) keeps single column, list mode, and cart badge',
      (tester) async {
    await pumpPos(
      tester,
      size: const Size(400, 800),
      layoutMode: 'list',
    );

    expect(find.byType(CashierOrderPane), findsNothing);
    expect(find.byIcon(Icons.shopping_cart_outlined), findsOneWidget);
    expect(find.byIcon(Icons.open_in_full), findsOneWidget);

    // Tapping list tile adds item and shows cart count badge + bottom bar.
    await tester.tap(find.text('Kopi 1'));
    await tester.pumpAndSettle();

    expect(find.text('Lihat Keranjang'), findsOneWidget);
    expect(find.text('1 Item di Keranjang'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
