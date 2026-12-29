import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pos_mobile_app/providers/system_settings_provider.dart';
import 'package:pos_mobile_app/screens/main_layout.dart';
import 'package:pos_mobile_app/widgets/custom_bottom_nav.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeSystemSettings extends SystemSettingsNotifier {
  final bool cashierMode;

  _FakeSystemSettings({this.cashierMode = false});

  @override
  SystemSettings build() => SystemSettings(
        cashierMode: cashierMode,
        isLoaded: true,
      );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> pumpShell(
    WidgetTester tester, {
    required Size size,
    bool cashierMode = false,
    String initialLocation = '/pos',
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final router = GoRouter(
      initialLocation: initialLocation,
      routes: [
        ShellRoute(
          builder: (context, state, child) => MainLayout(child: child),
          routes: [
            GoRoute(
              path: '/pos',
              builder: (_, __) => const Center(child: Text('POS_BODY')),
            ),
            GoRoute(
              path: '/history',
              builder: (_, __) => const Center(child: Text('HISTORY_BODY')),
            ),
            GoRoute(
              path: '/inventory',
              builder: (_, __) => const Center(child: Text('INVENTORY_BODY')),
            ),
            GoRoute(
              path: '/profile',
              builder: (_, __) => const Center(child: Text('PROFILE_BODY')),
            ),
          ],
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          systemSettingsNotifierProvider
              .overrideWith(() => _FakeSystemSettings(cashierMode: cashierMode)),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('phone (<800dp) keeps CustomBottomNav and hides NavigationRail',
      (tester) async {
    await pumpShell(tester, size: const Size(400, 800));

    expect(find.byType(CustomBottomNav), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('portrait tablet (800x1280) keeps CustomBottomNav',
      (tester) async {
    await pumpShell(tester, size: const Size(800, 1280));

    expect(find.byType(CustomBottomNav), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('wide landscape (>=800dp) shows NavigationRail and switches tabs',
      (tester) async {
    await pumpShell(tester, size: const Size(1280, 800));

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(VerticalDivider), findsOneWidget);
    expect(find.byType(CustomBottomNav), findsNothing);
    expect(find.text('POS_BODY'), findsOneWidget);

    await tester.tap(find.text('Inventaris'));
    await tester.pumpAndSettle();
    expect(find.text('INVENTORY_BODY'), findsOneWidget);

    await tester.tap(find.text('Riwayat'));
    await tester.pumpAndSettle();
    expect(find.text('HISTORY_BODY'), findsOneWidget);
    expect(find.byKey(const ValueKey('railUserAvatar')), findsOneWidget);
    expect(find.byKey(const ValueKey('railThemeToggle')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('railUserAvatar')));
    await tester.pumpAndSettle();
    expect(find.text('HISTORY_BODY'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('short landscape (800x360) hides extra rail chrome without overflow',
      (tester) async {
    await pumpShell(
      tester,
      size: const Size(800, 360),
      initialLocation: '/history',
    );

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byKey(const ValueKey('railUserAvatar')), findsNothing);
    expect(find.byKey(const ValueKey('railThemeToggle')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Mode Kasir on /pos hides both NavigationRail and BottomNav',
      (tester) async {
    await pumpShell(
      tester,
      size: const Size(1280, 800),
      cashierMode: true,
      initialLocation: '/pos',
    );

    expect(find.byType(NavigationRail), findsNothing);
    expect(find.byType(CustomBottomNav), findsNothing);
    expect(find.text('POS_BODY'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
