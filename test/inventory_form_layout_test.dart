import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile_app/data/database/app_database.dart';
import 'package:pos_mobile_app/providers/category_provider.dart';
import 'package:pos_mobile_app/screens/inventory/inventory_form_screen.dart';

class _FakeCategoryList extends CategoryList {
  @override
  Stream<List<KategoriData>> build() => Stream.value(const [
        KategoriData(id: 1, nama: 'Umum'),
        KategoriData(id: 2, nama: 'Makanan'),
      ]);
}

final _sampleBarang = BarangData(
  id: 1,
  nama: 'Kopi Susu',
  kategori: 'Makanan',
  harga: 18000,
  gambarPath: null,
  stok: 20,
  stokMinimal: 5,
  kelolaStok: true,
  isSynced: false,
  createdAt: DateTime(2026, 1, 1),
  updatedAt: DateTime(2026, 1, 1),
);

void main() {
  Future<void> pumpForm(
    WidgetTester tester, {
    required Size size,
    BarangData? barangToEdit,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          categoryListProvider.overrideWith(_FakeCategoryList.new),
        ],
        child: MaterialApp(
          home: InventoryFormScreen(barangToEdit: barangToEdit),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('tablet centers form within maxWidth 640 and stacks buttons',
      (tester) async {
    await pumpForm(
      tester,
      size: const Size(1280, 800),
      barangToEdit: _sampleBarang,
    );

    final saveButton = find.widgetWithText(ElevatedButton, 'Perbarui Barang');
    final deleteButton = find.text('Hapus Produk Ini');
    expect(saveButton, findsOneWidget);
    expect(deleteButton, findsOneWidget);

    final saveRect = tester.getRect(saveButton);
    final deleteRect = tester.getRect(deleteButton);

    expect(saveRect.width, equals(640));
    expect(saveRect.center.dx, closeTo(640, 1));
    expect(deleteRect.top, greaterThan(saveRect.bottom));
    expect(tester.takeException(), isNull);
  });

  testWidgets('phone keeps full width with 20dp horizontal padding',
      (tester) async {
    await pumpForm(tester, size: const Size(400, 800));

    final saveButton = find.widgetWithText(ElevatedButton, 'Simpan Barang');
    expect(saveButton, findsOneWidget);

    final saveRect = tester.getRect(saveButton);
    expect(saveRect.width, equals(360));
    expect(tester.takeException(), isNull);
  });
}
