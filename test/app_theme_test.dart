import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile_app/core/theme/app_theme.dart';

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
  });
}
