import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile_app/core/layout/cashier_breakpoints.dart';
import 'package:pos_mobile_app/screens/profile/operational_settings_screen.dart';
import 'package:pos_mobile_app/screens/profile/printer_settings_screen.dart';
import 'package:pos_mobile_app/screens/profile/profile_screen.dart';
import 'package:pos_mobile_app/screens/profile/system_settings_screen.dart';
import 'package:pos_mobile_app/widgets/google_sheets_sync_dialog.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> pumpScreen(
    WidgetTester tester,
    Widget screen, {
    required Size size,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(home: screen),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
      'ProfileScreen on tablet centers within 720dp, compacts cards, and opens Edit Profile as Dialog',
      (tester) async {
    await pumpScreen(
      tester,
      const ProfileScreen(),
      size: const Size(1280, 800),
    );

    final storeCard = find.ancestor(
      of: find.text('Toko & Struk'),
      matching: find.byType(Card),
    );
    expect(tester.getSize(storeCard).height, equals(120));

    final shiftButton = find.widgetWithText(
      FilledButton,
      'Ganti Shift / Edit Profil',
    );
    final buttonRect = tester.getRect(shiftButton);
    expect(buttonRect.width, equals(720));
    expect(buttonRect.center.dx, closeTo(640, 1));

    await tester.tap(shiftButton);
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsOneWidget);
    expect(find.text('Edit Profil Kasir'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Settings sub-screens center content within kMaxFormWidth',
      (tester) async {
    for (final (screen, anchor) in [
      (const OperationalSettingsScreen(), 'Pajak Transaksi (PPN / PB1)'),
      (const PrinterSettingsScreen(), 'Cari Printer Bluetooth'),
      (const SystemSettingsScreen(), 'Sinkronisasi Google Sheets'),
    ]) {
      await pumpScreen(tester, screen, size: const Size(1280, 800));

      final card = find
          .ancestor(of: find.text(anchor), matching: find.byType(Card))
          .first;
      final rect = tester.getRect(card);
      expect(rect.width, lessThanOrEqualTo(kMaxFormWidth));
      expect(rect.center.dx, closeTo(640, 1));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('GoogleSheetsSyncDialog opens as Dialog on tablet and BottomSheet on phone',
      (tester) async {
    await pumpScreen(
      tester,
      const SystemSettingsScreen(),
      size: const Size(1280, 800),
    );
    final sheetsTile = find.text('Sinkronisasi Google Sheets');
    await tester.ensureVisible(sheetsTile);
    await tester.pumpAndSettle();
    await tester.tap(sheetsTile);
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    expect(find.byType(GoogleSheetsSyncDialog), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);

    await pumpScreen(
      tester,
      const SystemSettingsScreen(),
      size: const Size(400, 800),
    );
    await tester.ensureVisible(sheetsTile);
    await tester.pumpAndSettle();
    await tester.tap(sheetsTile);
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    expect(find.byType(GoogleSheetsSyncDialog), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
