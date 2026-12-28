import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile_app/data/database/app_database.dart';
import 'package:pos_mobile_app/providers/category_provider.dart';
import 'package:pos_mobile_app/providers/inventory_provider.dart';
import 'package:pos_mobile_app/widgets/category_quick_picker_sheet.dart';

class _FakeCategoryList extends CategoryList {
  @override
  Stream<List<KategoriData>> build() {
    return Stream.value(const [
      KategoriData(id: 1, nama: 'Umum'),
      KategoriData(id: 2, nama: 'Makanan'),
      KategoriData(id: 3, nama: 'Minuman'),
    ]);
  }
}

void main() {
  Future<void> pumpOpener(
    WidgetTester tester, {
    required Size size,
    ValueChanged<String>? onCategorySelected,
    ValueChanged<ProductSortOption>? onSortSelected,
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
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => CategoryQuickPickerSheet.show(
                  context: context,
                  selectedCategory: 'Semua',
                  onCategorySelected: onCategorySelected ?? (_) {},
                  selectedSort: ProductSortOption.namaAsc,
                  onSortSelected: onSortSelected ?? (_) {},
                ),
                child: const Text('Buka'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();
  }

  Finder findDragHandle() => find.byWidgetPredicate(
        (w) =>
            w is Container &&
            w.constraints?.maxWidth == 40 &&
            w.constraints?.maxHeight == 4,
      );

  testWidgets('narrow screen (<600dp) opens bottom sheet with drag handle',
      (tester) async {
    ProductSortOption? pickedSort;
    await pumpOpener(
      tester,
      size: const Size(400, 800),
      onSortSelected: (sort) => pickedSort = sort,
    );

    expect(find.byType(Dialog), findsNothing);
    expect(find.byType(CategoryQuickPickerSheet), findsOneWidget);
    expect(findDragHandle(), findsOneWidget);

    await tester.tap(find.text(ProductSortOption.hargaAsc.label));
    await tester.pumpAndSettle();

    expect(pickedSort, ProductSortOption.hargaAsc);
    expect(find.byType(CategoryQuickPickerSheet), findsNothing);
  });

  testWidgets('wide screen (>=600dp) opens constrained Dialog without handle',
      (tester) async {
    String? pickedCategory;
    await pumpOpener(
      tester,
      size: const Size(800, 600),
      onCategorySelected: (cat) => pickedCategory = cat,
    );

    final dialogFinder = find.byType(Dialog);
    expect(dialogFinder, findsOneWidget);
    expect(find.byType(CategoryQuickPickerSheet), findsOneWidget);
    expect(findDragHandle(), findsNothing);

    final sheetSize = tester.getSize(find.byType(CategoryQuickPickerSheet));
    expect(sheetSize.width, lessThanOrEqualTo(500));
    expect(sheetSize.height, lessThanOrEqualTo(600 * 0.85));

    await tester.tap(find.text('Makanan'));
    await tester.pumpAndSettle();

    expect(pickedCategory, 'Makanan');
    expect(find.byType(Dialog), findsNothing);
  });

  testWidgets('wide Dialog closes via X button and barrier tap',
      (tester) async {
    await pumpOpener(tester, size: const Size(800, 600));
    expect(find.byType(Dialog), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);

    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
  });
}
