import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile_app/core/theme/app_theme.dart';
import 'package:pos_mobile_app/providers/system_settings_provider.dart';
import 'package:pos_mobile_app/screens/profile/system_settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

double _contrastRatio(Color a, Color b) {
  final l1 = a.computeLuminance();
  final l2 = b.computeLuminance();
  final lighter = math.max(l1, l2);
  final darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  group('AppTheme & Design Tokens', () {
    test('light theme uses brand navy palette, outlined cards, and semantic colors', () {
      final theme = AppTheme.buildTheme(
        brightness: Brightness.light,
        useGoogleFonts: false,
      );

      expect(theme.useMaterial3, isTrue);
      expect(theme.colorScheme.brightness, Brightness.light);
      expect(theme.colorScheme.primary, AppTheme.primaryColor);
      expect(theme.scaffoldBackgroundColor, theme.colorScheme.surface);

      // Outlined card contract: zero elevation + outlineVariant border
      expect(theme.cardTheme.elevation, 0);
      expect(theme.cardTheme.color, theme.colorScheme.surfaceContainerLowest);
      final shape = theme.cardTheme.shape as RoundedRectangleBorder;
      expect(shape.side.color, theme.colorScheme.outlineVariant);

      // Semantic extension attached
      final semantic = theme.extension<AppSemanticColors>();
      expect(semantic, isNotNull);
      expect(semantic!.success, AppSemanticColors.light.success);
    });

    test('dark theme pairs buttons to dark colorScheme instead of hardcoded blue', () {
      final theme = AppTheme.buildTheme(
        brightness: Brightness.dark,
        useGoogleFonts: false,
      );

      expect(theme.useMaterial3, isTrue);
      expect(theme.colorScheme.brightness, Brightness.dark);
      expect(theme.colorScheme.primary, isNot(Colors.blue));

      final btnBg = theme.elevatedButtonTheme.style?.backgroundColor
          ?.resolve(<WidgetState>{});
      final btnFg = theme.elevatedButtonTheme.style?.foregroundColor
          ?.resolve(<WidgetState>{});
      expect(btnBg, theme.colorScheme.primary);
      expect(btnFg, theme.colorScheme.onPrimary);

      final filledBg = theme.filledButtonTheme.style?.backgroundColor
          ?.resolve(<WidgetState>{});
      final filledFg = theme.filledButtonTheme.style?.foregroundColor
          ?.resolve(<WidgetState>{});
      expect(filledBg, theme.colorScheme.primary);
      expect(filledFg, theme.colorScheme.onPrimary);

      final semantic = theme.extension<AppSemanticColors>();
      expect(semantic, isNotNull);
      expect(semantic!.success, AppSemanticColors.dark.success);
    });

    test('spacing tokens stay on 4/8dp grid and tabular helper adds tabularFigures', () {
      for (final value in const [
        AppSpacing.xs,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.xxl,
        AppSpacing.xxxl,
      ]) {
        expect(value % 4, 0);
      }

      final styled = AppTypography.tabular(const TextStyle(fontSize: 16));
      expect(styled.fontFeatures, contains(const FontFeature.tabularFigures()));
    });

    testWidgets('AppSemanticColors.of resolves extension and falls back safely', (tester) async {
      late AppSemanticColors themedLight;
      late AppSemanticColors fallbackDark;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.buildTheme(
            brightness: Brightness.light,
            useGoogleFonts: false,
          ),
          home: Builder(
            builder: (context) {
              themedLight = AppSemanticColors.of(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(themedLight.success, AppSemanticColors.light.success);

      await tester.pumpWidget(
        MaterialApp(
          key: const ValueKey('darkFallbackApp'),
          theme: ThemeData.dark(),
          home: Builder(
            builder: (context) {
              fallbackDark = AppSemanticColors.of(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(fallbackDark.success, AppSemanticColors.dark.success);
    });

    test('all 6 theme presets meet WCAG AA contrast ratios in light and dark modes', () {
      expect(AppThemePreset.values, hasLength(6));
      expect(AppThemePreset.fromId(null), AppThemePreset.navy);
      expect(AppThemePreset.fromId('unknown'), AppThemePreset.navy);

      for (final preset in AppThemePreset.values) {
        for (final brightness in Brightness.values) {
          final theme = AppTheme.buildTheme(
            brightness: brightness,
            preset: preset,
            useGoogleFonts: false,
          );
          final cs = theme.colorScheme;

          expect(
            _contrastRatio(cs.primary, cs.onPrimary),
            greaterThanOrEqualTo(4.5),
            reason: '${preset.id} ($brightness) primary/onPrimary',
          );
          expect(
            _contrastRatio(cs.primaryContainer, cs.onPrimaryContainer),
            greaterThanOrEqualTo(4.5),
            reason: '${preset.id} ($brightness) primaryContainer/onPrimaryContainer',
          );
          expect(
            _contrastRatio(cs.surface, cs.onSurface),
            greaterThanOrEqualTo(7.0),
            reason: '${preset.id} ($brightness) surface/onSurface (WCAG AAA)',
          );
          expect(
            _contrastRatio(cs.surface, cs.onSurfaceVariant),
            greaterThanOrEqualTo(4.5),
            reason: '${preset.id} ($brightness) surface/onSurfaceVariant',
          );
          expect(
            _contrastRatio(cs.error, cs.onError),
            greaterThanOrEqualTo(4.5),
            reason: '${preset.id} ($brightness) error/onError',
          );
        }
      }
    });

    testWidgets('SystemSettingsScreen lets user pick theme color and persists it',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: SystemSettingsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        container.read(systemSettingsNotifierProvider).themePreset,
        AppThemePreset.navy,
      );

      final sageChip = find.byKey(const ValueKey('themeColorChip_sage'));
      await tester.ensureVisible(sageChip);
      await tester.pumpAndSettle();
      await tester.tap(sageChip);
      await tester.pumpAndSettle();

      expect(
        container.read(systemSettingsNotifierProvider).themePreset,
        AppThemePreset.sage,
      );

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('themeColor'), 'sage');
      expect(tester.takeException(), isNull);
    });
  });
}
