import 'package:flutter/material.dart';

/// 4/8dp spacing tokens aligned with Material 3 & spacing-audit rules.
/// Structural layout uses 8dp steps (sm, lg, xl, xxl); fine component-internal
/// spacing uses 4dp steps (xs, md).
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;
}

/// Material 3 corner radius tokens.
abstract final class AppRadius {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 28;
  static const double full = 999;
}

/// Typography helpers for POS numeric alignment.
abstract final class AppTypography {
  static const List<FontFeature> tabularFeatures = [
    FontFeature.tabularFigures(),
  ];

  static TextStyle tabular(TextStyle? style) =>
      (style ?? const TextStyle()).copyWith(fontFeatures: tabularFeatures);
}

/// Semantic colors (success, warning, info) paired for both light and dark
/// themes so status badges, stock indicators, and SnackBars never rely on
/// hardcoded `Colors.*` shades.
@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  final Color success;
  final Color onSuccess;
  final Color successContainer;
  final Color onSuccessContainer;

  final Color warning;
  final Color onWarning;
  final Color warningContainer;
  final Color onWarningContainer;

  final Color info;
  final Color onInfo;
  final Color infoContainer;
  final Color onInfoContainer;

  const AppSemanticColors({
    required this.success,
    required this.onSuccess,
    required this.successContainer,
    required this.onSuccessContainer,
    required this.warning,
    required this.onWarning,
    required this.warningContainer,
    required this.onWarningContainer,
    required this.info,
    required this.onInfo,
    required this.infoContainer,
    required this.onInfoContainer,
  });

  /// Emerald checkmark & slate-teal accents derived from `assets/icon/app_icon.jpeg`.
  static const light = AppSemanticColors(
    success: Color(0xFF147A4C),
    onSuccess: Color(0xFFFFFFFF),
    successContainer: Color(0xFFD3F3E2),
    onSuccessContainer: Color(0xFF083D24),
    warning: Color(0xFFA65100),
    onWarning: Color(0xFFFFFFFF),
    warningContainer: Color(0xFFFEF0D7),
    onWarningContainer: Color(0xFF5C2B00),
    info: Color(0xFF195D73),
    onInfo: Color(0xFFFFFFFF),
    infoContainer: Color(0xFFD4ECF4),
    onInfoContainer: Color(0xFF0A3342),
  );

  static const dark = AppSemanticColors(
    success: Color(0xFF5CE0A0),
    onSuccess: Color(0xFF05331E),
    successContainer: Color(0xFF0F4F32),
    onSuccessContainer: Color(0xFFC8F7DF),
    warning: Color(0xFFF5B942),
    onWarning: Color(0xFF3B2300),
    warningContainer: Color(0xFF573600),
    onWarningContainer: Color(0xFFFFE5B4),
    info: Color(0xFF7CCEE0),
    onInfo: Color(0xFF062D38),
    infoContainer: Color(0xFF154757),
    onInfoContainer: Color(0xFFCCEBF4),
  );

  /// Safe lookup that falls back to [light]/[dark] when a widget is tested
  /// inside a bare `MaterialApp` without `AppTheme`.
  static AppSemanticColors of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<AppSemanticColors>() ??
        (theme.brightness == Brightness.dark ? dark : light);
  }

  @override
  AppSemanticColors copyWith({
    Color? success,
    Color? onSuccess,
    Color? successContainer,
    Color? onSuccessContainer,
    Color? warning,
    Color? onWarning,
    Color? warningContainer,
    Color? onWarningContainer,
    Color? info,
    Color? onInfo,
    Color? infoContainer,
    Color? onInfoContainer,
  }) {
    return AppSemanticColors(
      success: success ?? this.success,
      onSuccess: onSuccess ?? this.onSuccess,
      successContainer: successContainer ?? this.successContainer,
      onSuccessContainer: onSuccessContainer ?? this.onSuccessContainer,
      warning: warning ?? this.warning,
      onWarning: onWarning ?? this.onWarning,
      warningContainer: warningContainer ?? this.warningContainer,
      onWarningContainer: onWarningContainer ?? this.onWarningContainer,
      info: info ?? this.info,
      onInfo: onInfo ?? this.onInfo,
      infoContainer: infoContainer ?? this.infoContainer,
      onInfoContainer: onInfoContainer ?? this.onInfoContainer,
    );
  }

  @override
  AppSemanticColors lerp(ThemeExtension<AppSemanticColors>? other, double t) {
    if (other is! AppSemanticColors) return this;
    return AppSemanticColors(
      success: Color.lerp(success, other.success, t)!,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
      successContainer:
          Color.lerp(successContainer, other.successContainer, t)!,
      onSuccessContainer:
          Color.lerp(onSuccessContainer, other.onSuccessContainer, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      onWarning: Color.lerp(onWarning, other.onWarning, t)!,
      warningContainer:
          Color.lerp(warningContainer, other.warningContainer, t)!,
      onWarningContainer:
          Color.lerp(onWarningContainer, other.onWarningContainer, t)!,
      info: Color.lerp(info, other.info, t)!,
      onInfo: Color.lerp(onInfo, other.onInfo, t)!,
      infoContainer: Color.lerp(infoContainer, other.infoContainer, t)!,
      onInfoContainer: Color.lerp(onInfoContainer, other.onInfoContainer, t)!,
    );
  }
}

/// Preset warna tema kurasi dengan saturasi lembut & kontras WCAG AA/AAA
/// untuk kenyamanan pemakaian kasir jangka panjang (mode Terang & Gelap).
enum AppThemePreset {
  navy(
    id: 'navy',
    label: 'Navy',
    seedColor: Color(0xFF12263A),
    variant: DynamicSchemeVariant.tonalSpot,
  ),
  sage(
    id: 'sage',
    label: 'Sage',
    seedColor: Color(0xFF2E6B4E),
    variant: DynamicSchemeVariant.tonalSpot,
  ),
  teal(
    id: 'teal',
    label: 'Teal',
    seedColor: Color(0xFF1B6B73),
    variant: DynamicSchemeVariant.tonalSpot,
  ),
  coffee(
    id: 'coffee',
    label: 'Kopi',
    seedColor: Color(0xFF7A4E32),
    variant: DynamicSchemeVariant.tonalSpot,
  ),
  indigo(
    id: 'indigo',
    label: 'Indigo',
    seedColor: Color(0xFF3A549C),
    variant: DynamicSchemeVariant.tonalSpot,
  ),
  graphite(
    id: 'graphite',
    label: 'Grafit',
    seedColor: Color(0xFF4A5568),
    variant: DynamicSchemeVariant.neutral,
  );

  const AppThemePreset({
    required this.id,
    required this.label,
    required this.seedColor,
    required this.variant,
  });

  final String id;
  final String label;
  final Color seedColor;
  final DynamicSchemeVariant variant;

  static AppThemePreset fromId(String? id) {
    if (id == null || id.isEmpty) return AppThemePreset.navy;
    for (final preset in AppThemePreset.values) {
      if (preset.id == id) return preset;
    }
    return AppThemePreset.navy;
  }
}

class AppTheme {
  /// Deep Navy brand color extracted from `assets/icon/app_icon.jpeg`.
  static const Color primaryColor = Color(0xFF12263A);
  static const Color secondaryColor = Color(0xFF1F5A6E);
  static const Color tertiaryColor = Color(0xFF147A4C);

  static final ColorScheme _lightColorScheme = ColorScheme.fromSeed(
    seedColor: primaryColor,
    brightness: Brightness.light,
  ).copyWith(
    primary: primaryColor,
    onPrimary: const Color(0xFFFFFFFF),
    primaryContainer: const Color(0xFFD6E5F0),
    onPrimaryContainer: const Color(0xFF0C1B2A),
    secondary: secondaryColor,
    onSecondary: const Color(0xFFFFFFFF),
    secondaryContainer: const Color(0xFFD2EAF0),
    onSecondaryContainer: const Color(0xFF0A3240),
    tertiary: tertiaryColor,
    onTertiary: const Color(0xFFFFFFFF),
    tertiaryContainer: const Color(0xFFD3F3E2),
    onTertiaryContainer: const Color(0xFF083D24),
    error: const Color(0xFFBA1A1A),
    onError: const Color(0xFFFFFFFF),
    errorContainer: const Color(0xFFFFDAD6),
    onErrorContainer: const Color(0xFF410002),
    surface: const Color(0xFFF4F8FA),
    onSurface: const Color(0xFF10202E),
    onSurfaceVariant: const Color(0xFF485E6E),
    surfaceContainerLowest: const Color(0xFFFFFFFF),
    surfaceContainerLow: const Color(0xFFEDF3F6),
    surfaceContainer: const Color(0xFFE6EEF2),
    surfaceContainerHigh: const Color(0xFFDDE7EC),
    surfaceContainerHighest: const Color(0xFFD4E1E7),
    outline: const Color(0xFF6F8594),
    outlineVariant: const Color(0xFFCBD9E0),
  );

  static final ColorScheme _darkColorScheme = ColorScheme.fromSeed(
    seedColor: primaryColor,
    brightness: Brightness.dark,
  ).copyWith(
    primary: const Color(0xFF8EC5E8),
    onPrimary: const Color(0xFF082438),
    primaryContainer: const Color(0xFF1B4260),
    onPrimaryContainer: const Color(0xFFD6ECFA),
    secondary: const Color(0xFF7CCEE0),
    onSecondary: const Color(0xFF062D38),
    secondaryContainer: const Color(0xFF154757),
    onSecondaryContainer: const Color(0xFFCCEBF4),
    tertiary: const Color(0xFF5CE0A0),
    onTertiary: const Color(0xFF05331E),
    tertiaryContainer: const Color(0xFF0F4F32),
    onTertiaryContainer: const Color(0xFFC8F7DF),
    error: const Color(0xFFFFB4AB),
    onError: const Color(0xFF690005),
    errorContainer: const Color(0xFF93000A),
    onErrorContainer: const Color(0xFFFFDAD6),
    surface: const Color(0xFF0D1824),
    onSurface: const Color(0xFFE6EFF5),
    onSurfaceVariant: const Color(0xFF9BB0C0),
    surfaceContainerLowest: const Color(0xFF09111A),
    surfaceContainerLow: const Color(0xFF122233),
    surfaceContainer: const Color(0xFF16293D),
    surfaceContainerHigh: const Color(0xFF1C334A),
    surfaceContainerHighest: const Color(0xFF233E59),
    outline: const Color(0xFF698296),
    outlineVariant: const Color(0xFF294054),
  );

  static ColorScheme colorSchemeFor({
    required AppThemePreset preset,
    required Brightness brightness,
  }) {
    final isDark = brightness == Brightness.dark;
    if (preset == AppThemePreset.navy) {
      return isDark ? _darkColorScheme : _lightColorScheme;
    }
    return ColorScheme.fromSeed(
      seedColor: preset.seedColor,
      brightness: brightness,
      dynamicSchemeVariant: preset.variant,
    );
  }

  static ThemeData get lightTheme => buildTheme(brightness: Brightness.light);

  static ThemeData get darkTheme => buildTheme(brightness: Brightness.dark);

  /// Builds the app [ThemeData]. Set [useGoogleFonts] to `false` in offline
  /// unit/widget tests where runtime font fetching is disabled.
  static ThemeData buildTheme({
    required Brightness brightness,
    AppThemePreset preset = AppThemePreset.navy,
    bool useGoogleFonts = true,
  }) {
    final isDark = brightness == Brightness.dark;
    final scheme = colorSchemeFor(preset: preset, brightness: brightness);
    final semantic = isDark ? AppSemanticColors.dark : AppSemanticColors.light;
    final cardSurface =
        isDark ? scheme.surfaceContainerLow : scheme.surfaceContainerLowest;
    final navSurface =
        isDark ? scheme.surfaceContainerLow : scheme.surfaceContainerLowest;
    final dialogSurface =
        isDark ? scheme.surfaceContainer : scheme.surfaceContainerLowest;

    final platformTextTheme =
        isDark ? ThemeData.dark().textTheme : ThemeData.light().textTheme;
    // Font PlusJakartaSans dibundle lokal di assets/fonts/ (offline-first, tanpa
    // fetch jaringan). Parameter [useGoogleFonts] dipertahankan untuk kompatibilitas test.
    final baseTextTheme = platformTextTheme.apply(
      fontFamily: useGoogleFonts ? 'PlusJakartaSans' : null,
      bodyColor: scheme.onSurface,
      displayColor: scheme.onSurface,
    );

    final textTheme = baseTextTheme.copyWith(
      headlineSmall: baseTextTheme.headlineSmall?.copyWith(
        fontSize: 24,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
      ),
      titleLarge: baseTextTheme.titleLarge?.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
      ),
      titleMedium: baseTextTheme.titleMedium?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
      titleSmall: baseTextTheme.titleSmall?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
      bodyLarge: baseTextTheme.bodyLarge?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w400,
      ),
      bodyMedium: baseTextTheme.bodyMedium?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w400,
      ),
      bodySmall: baseTextTheme.bodySmall?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w400,
      ),
      labelLarge: baseTextTheme.labelLarge?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
      labelMedium: baseTextTheme.labelMedium?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
      labelSmall: baseTextTheme.labelSmall?.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w500,
      ),
    );

    final defaultButtonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      textTheme: textTheme,
      extensions: [semantic],
      appBarTheme: AppBarTheme(
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: navSurface,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: textTheme.titleMedium?.copyWith(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: cardSurface,
        surfaceTintColor: Colors.transparent,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: navSurface,
        minWidth: 88,
        useIndicator: true,
        indicatorColor: scheme.primaryContainer,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(color: scheme.primary.withValues(alpha: 0.4)),
        ),
        selectedIconTheme: IconThemeData(
          color: scheme.onPrimaryContainer,
          size: 22,
        ),
        unselectedIconTheme: IconThemeData(
          color: scheme.onSurfaceVariant,
          size: 22,
        ),
        selectedLabelTextStyle: textTheme.labelMedium?.copyWith(
          color: scheme.primary,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelTextStyle: textTheme.labelMedium?.copyWith(
          color: scheme.onSurfaceVariant,
          fontWeight: FontWeight.w500,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: navSurface,
        indicatorColor: scheme.primaryContainer,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(color: scheme.primary.withValues(alpha: 0.4)),
        ),
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected
                ? scheme.onPrimaryContainer
                : scheme.onSurfaceVariant,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return textTheme.labelMedium?.copyWith(
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          );
        }),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(
            vertical: AppSpacing.md,
            horizontal: AppSpacing.xl,
          ),
          shape: defaultButtonShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          disabledBackgroundColor: scheme.surfaceContainerHighest,
          disabledForegroundColor: scheme.onSurfaceVariant,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(
            vertical: AppSpacing.md,
            horizontal: AppSpacing.xl,
          ),
          shape: defaultButtonShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.primary,
          side: BorderSide(color: scheme.outline),
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(
            vertical: AppSpacing.md,
            horizontal: AppSpacing.lg,
          ),
          shape: defaultButtonShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.primary,
          minimumSize: const Size(48, 44),
          shape: defaultButtonShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: cardSurface,
        selectedColor: scheme.primaryContainer,
        side: BorderSide(color: scheme.outlineVariant),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        labelStyle: textTheme.labelMedium?.copyWith(color: scheme.onSurface),
        secondaryLabelStyle: textTheme.labelMedium?.copyWith(
          color: scheme.onPrimaryContainer,
          fontWeight: FontWeight.w700,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardSurface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: scheme.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: scheme.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: scheme.error, width: 1.5),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: dialogSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: dialogSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        headerBackgroundColor: scheme.primary,
        headerForegroundColor: scheme.onPrimary,
        rangePickerBackgroundColor: dialogSurface,
        rangePickerSurfaceTintColor: Colors.transparent,
        rangePickerHeaderBackgroundColor: scheme.primary,
        rangePickerHeaderForegroundColor: scheme.onPrimary,
        rangeSelectionBackgroundColor: scheme.primaryContainer,
        todayBorder: BorderSide(color: scheme.primary),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: navSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.xl),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
    );
  }
}
