import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:pos_mobile_app/data/database/app_database.dart';
import 'package:pos_mobile_app/providers/cart_provider.dart';
import 'package:pos_mobile_app/providers/operational_settings_provider.dart';
import 'package:pos_mobile_app/screens/pos/widgets/cart_bottom_sheet.dart';
import 'package:pos_mobile_app/utils/currency_formatter.dart';

BarangData _barang(int id) => BarangData(
      id: id,
      nama: id == 1
          ? 'Produk Dengan Nama Sangat Panjang Untuk Uji Overflow'
          : 'Item $id',
      kategori: 'Umum',
      harga: 14000 * id,
      stok: 100,
      stokMinimal: 5,
      kelolaStok: true,
      isSynced: true,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );

const _paymentScroll = ValueKey('checkoutPaymentScroll');
const _quickLabels = ['Uang pas', '20rb', '50rb', '100rb'];

/// Opens the shared sheet and returns the cart grand total.
Future<int> _openSheet(
  WidgetTester tester,
  Size size, {
  required int itemCount,
  required Brightness brightness,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final container = ProviderContainer();
  addTearDown(container.dispose);
  for (var id = 1; id <= itemCount; id++) {
    container.read(cartProvider.notifier).addItem(_barang(id));
  }

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: ThemeData(useMaterial3: true, brightness: brightness),
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () => CartBottomSheet.show(context),
                child: const Text('Buka Keranjang'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Buka Keranjang'));
  await tester.pumpAndSettle();

  return container
      .read(cartProvider.notifier)
      .getGrandTotal(container.read(operationalSettingsNotifierProvider));
}

Future<void> _openKeyboard(
  WidgetTester tester,
  Size size,
  double inset,
) async {
  final field = find.byType(TextField).first;
  // Bring the cash field into view inside the right-column scroll area,
  // then focus it before simulating the keyboard inset.
  await tester.ensureVisible(field);
  await tester.pumpAndSettle();
  await tester.tap(field);
  await tester.pump();
  tester.view.viewInsets = FakeViewPadding(bottom: inset);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  const sizes = [
    Size(640, 360),
    Size(800, 360),
    Size(360, 640),
    Size(1280, 800),
  ];
  const itemCounts = [1, 5, 15, 40];
  const themes = [Brightness.light, Brightness.dark];

  double keyboardInsetFor(Size size) {
    if (size.height < 480) return 200;
    if (size.height >= 800) return 300;
    return 300;
  }

  for (final size in sizes) {
    for (final itemCount in itemCounts) {
      for (final brightness in themes) {
        for (final keyboard in [false, true]) {
          testWidgets(
            'cart sheet ${size.width.toInt()}x${size.height.toInt()} '
            '$itemCount items ${brightness.name} '
            '${keyboard ? 'keyboard' : 'no keyboard'}',
            (tester) async {
              final inset = keyboardInsetFor(size);
              // Compact keyboard mode kicks in only when the keyboard leaves
              // less than ~480dp of usable height.
              final keyboardMode = keyboard && size.height - inset < 480;
              final isDialog = size.width >= CartBottomSheet.dialogBreakpoint;
              final grandTotal = await _openSheet(
                tester,
                size,
                itemCount: itemCount,
                brightness: brightness,
              );
              if (keyboard) {
                await _openKeyboard(tester, size, inset);
              }

              expect(tester.takeException(), isNull);

              final sheetRect = tester.getRect(find.byType(CartBottomSheet));

              final sheetHeight =
                  tester.getSize(find.byType(CartBottomSheet)).height;
              expect(sheetHeight, lessThanOrEqualTo(size.height * 0.9 + 1));

              expect(find.byType(Dialog),
                  isDialog ? findsOneWidget : findsNothing);
              expect(find.byType(BottomSheet),
                  isDialog ? findsNothing : findsOneWidget);
              expect(
                find.byKey(const ValueKey('checkoutDialogClose')),
                isDialog && !keyboardMode ? findsOneWidget : findsNothing,
              );
              if (isDialog) {
                expect(
                  sheetRect.width,
                  lessThanOrEqualTo(CartBottomSheet.dialogMaxWidth + 0.1),
                );
                expect(
                  sheetHeight,
                  lessThanOrEqualTo(
                    size.height * CartBottomSheet.dialogHeightFactor + 1,
                  ),
                );
                // Dialog is centered horizontally.
                expect(sheetRect.center.dx, closeTo(size.width / 2, 1));
              } else {
                expect(sheetRect.width, closeTo(size.width, 0.1));
                // Phone bottom sheet keeps the full-width sheet chrome.
                expect(sheetRect.bottom, closeTo(size.height, 0.1));
              }

              final keyboardInset =
                  keyboard ? tester.view.viewInsets.bottom : 0.0;
              final keyboardTop = size.height - keyboardInset;

              if (keyboardMode) {
                // Compact keyboard mode: total + cash field + live change.
                expect(find.text('$itemCount jenis · $itemCount pcs'),
                    findsNothing);
                expect(
                    find.byKey(const ValueKey('cartItemList')), findsNothing);
                expect(find.text('Selesaikan Transaksi'), findsNothing);
                expect(
                  find.byKey(const ValueKey('keyboardModeTotal')),
                  findsOneWidget,
                );

                final fieldRect = tester.getRect(find.byType(TextField).first);
                expect(fieldRect.top, greaterThanOrEqualTo(sheetRect.top - 1));
                expect(fieldRect.bottom, lessThanOrEqualTo(keyboardTop + 1));

                final changeLine =
                    find.byKey(const ValueKey('keyboardChangeLine'));
                expect(changeLine, findsOneWidget);
                expect(
                  tester.getRect(changeLine).bottom,
                  lessThanOrEqualTo(keyboardTop + 1),
                );

                // Toggle, chips and confirm button are hidden meanwhile.
                for (final label in _quickLabels) {
                  expect(
                    find.byKey(ValueKey('quickAmount_$label')),
                    findsNothing,
                  );
                }
                expect(find.text('QRIS / Transfer'), findsNothing);
                expect(find.text('QRIS'), findsNothing);
              } else {
                // Item count label is "N jenis · M pcs".
                expect(
                  find.text('$itemCount jenis · $itemCount pcs'),
                  findsOneWidget,
                );

                // Count chip + clear action form a group in the top-right.
                final countRect =
                    tester.getRect(find.byKey(const ValueKey('itemCountChip')));
                final clearRect = tester
                    .getRect(find.byKey(const ValueKey('clearCartAction')));
                if (isDialog) {
                  // Dialog places the explicit close button at the far right.
                  final closeRect = tester.getRect(
                    find.byKey(const ValueKey('checkoutDialogClose')),
                  );
                  expect(closeRect.right,
                      greaterThanOrEqualTo(sheetRect.right - 16));
                  expect(
                      clearRect.right, lessThanOrEqualTo(closeRect.left + 1));
                } else {
                  expect(clearRect.right,
                      greaterThanOrEqualTo(sheetRect.right - 16));
                }
                expect(countRect.right, lessThanOrEqualTo(clearRect.left + 1));
                if (isDialog) {
                  expect(clearRect.center.dx, greaterThan(sheetRect.center.dx));
                } else {
                  expect(countRect.center.dx, greaterThan(sheetRect.center.dx));
                }
                expect(
                  countRect.bottom,
                  lessThan(sheetRect.top + sheetRect.height * 0.3),
                );

                // Pinned total stays visible above the scrollable area.
                final totalText = CurrencyFormatter.formatRupiah(grandTotal);
                final pinnedTotal = find.byKey(const ValueKey('pinnedTotal'));
                expect(
                  find.descendant(
                    of: pinnedTotal,
                    matching: find.text(totalText),
                  ),
                  findsOneWidget,
                );
                final totalRect = tester.getRect(pinnedTotal);
                expect(totalRect.top, greaterThanOrEqualTo(sheetRect.top));
                // Pinned total lives above the payment scroll viewport.
                expect(
                  totalRect.bottom,
                  lessThanOrEqualTo(
                    tester.getRect(find.byKey(_paymentScroll)).top + 1,
                  ),
                );

                // Confirm button is always pinned and reachable.
                final confirm = find.text('Selesaikan Transaksi');
                expect(confirm, findsOneWidget);
                expect(
                  tester.getRect(confirm).bottom,
                  lessThanOrEqualTo(keyboardTop + 1),
                );

                // The cash field itself never sits under the keyboard.
                final fieldRect = tester.getRect(find.byType(TextField).first);
                expect(
                  fieldRect.bottom,
                  lessThanOrEqualTo(keyboardTop + 1),
                );

                if (keyboard) {
                  // Chips are hidden while the keyboard is open.
                  for (final label in _quickLabels) {
                    expect(
                      find.byKey(ValueKey('quickAmount_$label')),
                      findsNothing,
                    );
                  }
                } else {
                  // Equal-width quick amount chips, fully inside the sheet.
                  final widths = <double>[];
                  for (final label in _quickLabels) {
                    final chip = find.byKey(ValueKey('quickAmount_$label'));
                    expect(chip, findsOneWidget);
                    final rect = tester.getRect(chip);
                    widths.add(rect.width);
                    expect(rect.left, greaterThanOrEqualTo(sheetRect.left));
                    expect(rect.right, lessThanOrEqualTo(sheetRect.right));
                  }
                  expect(widths.reduce((a, b) => a < b ? a : b),
                      closeTo(widths.reduce((a, b) => a > b ? a : b), 0.5));
                }

                // Card rows keep a >=56dp height and the list scrolls.
                final row = tester.getSize(
                  find.byKey(const ValueKey('cartItemRow_0')),
                );
                expect(row.height, greaterThanOrEqualTo(56));

                if (itemCount > 1) {
                  final list = find.byKey(const ValueKey('cartItemList'));
                  expect(list, findsOneWidget);
                  await tester.drag(list, const Offset(0, -10000));
                  await tester.pumpAndSettle();
                  expect(find.text('Item $itemCount'), findsOneWidget);
                  expect(
                    find.text('Selesaikan Transaksi'),
                    findsOneWidget,
                  );
                  expect(tester.takeException(), isNull);
                }
              }
            },
          );
        }
      }
    }
  }

  testWidgets(
      'keyboard mode keeps field + live change above keyboard, '
      'Done restores the normal layout', (tester) async {
    const size = Size(640, 360);
    const inset = 200.0;
    final grandTotal = await _openSheet(
      tester,
      size,
      itemCount: 5,
      brightness: Brightness.light,
    );

    // Type in the normal layout first, then open the keyboard: the value must
    // survive the switch to keyboard mode.
    final field = find.byType(TextField).first;
    await tester.enterText(field, '30000');
    await tester.pumpAndSettle();
    expect(find.text('30.000'), findsOneWidget);

    await _openKeyboard(tester, size, inset);

    // Compact layout: field, total line and live change are above the
    // keyboard; toggle/chips/confirm are hidden.
    expect(find.byKey(const ValueKey('keyboardModeTotal')), findsOneWidget);
    expect(find.text('Selesaikan Transaksi'), findsNothing);
    final keyboardTop = size.height - inset;
    expect(tester.getRect(field).bottom, lessThanOrEqualTo(keyboardTop + 1));

    // Focus and the typed value survived the layout switch (no new
    // controller/focus node): the same node still owns focus.
    final editable = tester.widget<EditableText>(find.byType(EditableText));
    expect(editable.focusNode.hasFocus, isTrue);
    expect(find.text('30.000'), findsOneWidget);

    // Typing through the surviving focus connection updates the live line.
    await tester.enterText(field, '${grandTotal + 5000}');
    await tester.pumpAndSettle();
    expect(
      find.text(
        CurrencyFormatter.formatRupiah(grandTotal + 5000, withSymbol: false),
      ),
      findsOneWidget,
    );
    expect(
      find.text('Kembalian ${CurrencyFormatter.formatRupiah(5000)}'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);

    // Done closes the keyboard -> normal layout returns with the value.
    await tester.testTextInput.receiveAction(TextInputAction.done);
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('keyboardModeTotal')), findsNothing);
    expect(find.text('Selesaikan Transaksi'), findsOneWidget);
    expect(find.text('Kembalian'), findsOneWidget);
    expect(
      find.text(
        CurrencyFormatter.formatRupiah(grandTotal + 5000, withSymbol: false),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('cash input is digits-only with thousand separators',
      (tester) async {
    final grandTotal = await _openSheet(
      tester,
      const Size(800, 360),
      itemCount: 5,
      brightness: Brightness.light,
    );

    await tester.enterText(find.byType(TextField).first, '250abc000');
    await tester.pumpAndSettle();
    expect(find.text('250.000'), findsOneWidget);

    await tester.ensureVisible(
      find.byKey(const ValueKey('quickAmount_50rb')),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('quickAmount_50rb')));
    await tester.pumpAndSettle();
    expect(find.text('50.000'), findsOneWidget);

    await tester.ensureVisible(
      find.byKey(const ValueKey('quickAmount_Uang pas')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('quickAmount_Uang pas')));
    await tester.pumpAndSettle();
    expect(
      find.text(CurrencyFormatter.formatRupiah(grandTotal, withSymbol: false)),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('599dp width keeps the phone bottom sheet', (tester) async {
    await _openSheet(
      tester,
      const Size(599, 700),
      itemCount: 3,
      brightness: Brightness.light,
    );

    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.byType(Dialog), findsNothing);
    expect(find.byKey(const ValueKey('checkoutDialogClose')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('600dp width opens the centered checkout dialog', (tester) async {
    await _openSheet(
      tester,
      const Size(600, 700),
      itemCount: 3,
      brightness: Brightness.light,
    );

    expect(find.byType(Dialog), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.byKey(const ValueKey('checkoutDialogClose')), findsOneWidget);
    final rect = tester.getRect(find.byType(CartBottomSheet));
    expect(rect.width, lessThanOrEqualTo(CartBottomSheet.dialogMaxWidth + 0.1));
    expect(rect.center.dx, closeTo(300, 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'wide dialog close button and barrier dismiss, confirm stays pinned',
      (tester) async {
    await _openSheet(
      tester,
      const Size(900, 700),
      itemCount: 40,
      brightness: Brightness.light,
    );

    expect(find.byType(Dialog), findsOneWidget);
    final confirmBefore = tester.getRect(find.text('Selesaikan Transaksi'));
    final totalBefore =
        tester.getRect(find.byKey(const ValueKey('pinnedTotal')));

    await tester.drag(
        find.byKey(const ValueKey('cartItemList')), const Offset(0, -10000));
    await tester.pumpAndSettle();
    expect(find.text('Item 40'), findsOneWidget);
    expect(tester.getRect(find.text('Selesaikan Transaksi')), confirmBefore);
    expect(
        tester.getRect(find.byKey(const ValueKey('pinnedTotal'))), totalBefore);

    // Explicit header close button dismisses the dialog.
    await tester.tap(find.byKey(const ValueKey('checkoutDialogClose')));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    expect(find.byType(CartBottomSheet), findsNothing);

    // Reopen and dismiss via the barrier.
    await tester.tap(find.text('Buka Keranjang'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    expect(find.byType(CartBottomSheet), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sections share 20dp horizontal grid and CTA has bottom breathing room',
      (tester) async {
    await _openSheet(
      tester,
      const Size(1280, 800),
      itemCount: 2,
      brightness: Brightness.light,
    );

    final sheetRect = tester.getRect(find.byType(CartBottomSheet));
    final itemRowRect =
        tester.getRect(find.byKey(const ValueKey('cartItemRow_0')));
    final totalLabelRect = tester.getRect(find.text('Total Pembayaran'));
    final toggleRect =
        tester.getRect(find.byType(SegmentedButton<MetodePembayaran>));
    final cashFieldRect = tester.getRect(find.byType(TextFormField));
    final confirmRect = tester
        .getRect(find.widgetWithText(ElevatedButton, 'Selesaikan Transaksi'));

    expect(itemRowRect.left - sheetRect.left, closeTo(20, 0.5));
    expect(sheetRect.right - itemRowRect.right, closeTo(20, 0.5));
    expect(totalLabelRect.left - sheetRect.left, closeTo(20, 0.5));
    expect(toggleRect.left - sheetRect.left, closeTo(20, 0.5));
    expect(sheetRect.right - toggleRect.right, closeTo(20, 0.5));
    expect(cashFieldRect.left - sheetRect.left, closeTo(20, 0.5));
    expect(sheetRect.right - cashFieldRect.right, closeTo(20, 0.5));
    expect(confirmRect.left - sheetRect.left, closeTo(20, 0.5));
    expect(sheetRect.right - confirmRect.right, closeTo(20, 0.5));
    expect(sheetRect.bottom - confirmRect.bottom, greaterThanOrEqualTo(16));
    expect(tester.takeException(), isNull);
  });
}
