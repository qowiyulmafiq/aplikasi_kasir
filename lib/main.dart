import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/layout/cashier_orientation.dart';
import 'core/theme/app_theme.dart';
import 'core/router/app_router.dart';
import 'providers/system_settings_provider.dart';

void main() {
  runApp(const ProviderScope(child: PosApp()));
}

class PosApp extends ConsumerWidget {
  const PosApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(systemSettingsNotifierProvider);

    return MaterialApp.router(
      title: 'Kasir Kulo',
      debugShowCheckedModeBanner: false,
      locale: const Locale('id', 'ID'),
      supportedLocales: const [
        Locale('id', 'ID'),
        Locale('en', 'US'),
      ],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: AppTheme.buildTheme(
        brightness: Brightness.light,
        preset: settings.themePreset,
      ),
      darkTheme: AppTheme.buildTheme(
        brightness: Brightness.dark,
        preset: settings.themePreset,
      ),
      themeMode: settings.flutterThemeMode,
      routerConfig: appRouter,
      builder: (context, child) => CashierOrientationController(
        isPhone: MediaQuery.sizeOf(context).shortestSide < 600,
        cashierMode: settings.cashierMode,
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }
}
