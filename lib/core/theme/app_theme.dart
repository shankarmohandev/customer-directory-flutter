import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Semantic colors shared across light and dark themes so widgets never
/// hardcode brightness-specific hex values.
@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.border,
    required this.subtleSurface,
    required this.primaryText,
    required this.secondaryText,
    required this.mutedText,
    required this.accentSoft,
    required this.warningBackground,
    required this.warningBorder,
    required this.warningForeground,
    required this.errorBackground,
    required this.errorBorder,
    required this.errorForeground,
    required this.cardShadow,
  });

  final Color border;
  final Color subtleSurface;
  final Color primaryText;
  final Color secondaryText;
  final Color mutedText;
  final Color accentSoft;
  final Color warningBackground;
  final Color warningBorder;
  final Color warningForeground;
  final Color errorBackground;
  final Color errorBorder;
  final Color errorForeground;
  final Color cardShadow;

  static const light = AppSemanticColors(
    border: Color(0xFFE2E8F0),
    subtleSurface: Color(0xFFF1F5F9),
    primaryText: Color(0xFF0F172A),
    secondaryText: Color(0xFF475569),
    mutedText: Color(0xFF64748B),
    accentSoft: Color(0xFFEEF2FF),
    warningBackground: Color(0xFFFFFBEB),
    warningBorder: Color(0xFFFDE68A),
    warningForeground: Color(0xFFB45309),
    errorBackground: Color(0xFFFEF2F2),
    errorBorder: Color(0xFFFECACA),
    errorForeground: Color(0xFFB91C1C),
    cardShadow: Color(0x0A0F172A),
  );

  static const dark = AppSemanticColors(
    border: Color(0xFF27272A),
    subtleSurface: Color(0xFF18181B),
    primaryText: Color(0xFFFAFAFA),
    secondaryText: Color(0xFFD4D4D8),
    mutedText: Color(0xFFA1A1AA),
    accentSoft: Color(0xFF191B3A),
    warningBackground: Color(0xFF271A06),
    warningBorder: Color(0xFF66430B),
    warningForeground: Color(0xFFFCD34D),
    errorBackground: Color(0xFF290F12),
    errorBorder: Color(0xFF6E1E26),
    errorForeground: Color(0xFFFCA5A5),
    cardShadow: Color(0x00000000),
  );

  @override
  AppSemanticColors copyWith({
    Color? border,
    Color? subtleSurface,
    Color? primaryText,
    Color? secondaryText,
    Color? mutedText,
    Color? accentSoft,
    Color? warningBackground,
    Color? warningBorder,
    Color? warningForeground,
    Color? errorBackground,
    Color? errorBorder,
    Color? errorForeground,
    Color? cardShadow,
  }) {
    return AppSemanticColors(
      border: border ?? this.border,
      subtleSurface: subtleSurface ?? this.subtleSurface,
      primaryText: primaryText ?? this.primaryText,
      secondaryText: secondaryText ?? this.secondaryText,
      mutedText: mutedText ?? this.mutedText,
      accentSoft: accentSoft ?? this.accentSoft,
      warningBackground: warningBackground ?? this.warningBackground,
      warningBorder: warningBorder ?? this.warningBorder,
      warningForeground: warningForeground ?? this.warningForeground,
      errorBackground: errorBackground ?? this.errorBackground,
      errorBorder: errorBorder ?? this.errorBorder,
      errorForeground: errorForeground ?? this.errorForeground,
      cardShadow: cardShadow ?? this.cardShadow,
    );
  }

  @override
  AppSemanticColors lerp(covariant AppSemanticColors? other, double t) {
    if (other == null) return this;
    return AppSemanticColors(
      border: Color.lerp(border, other.border, t)!,
      subtleSurface: Color.lerp(subtleSurface, other.subtleSurface, t)!,
      primaryText: Color.lerp(primaryText, other.primaryText, t)!,
      secondaryText: Color.lerp(secondaryText, other.secondaryText, t)!,
      mutedText: Color.lerp(mutedText, other.mutedText, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      warningBackground: Color.lerp(
        warningBackground,
        other.warningBackground,
        t,
      )!,
      warningBorder: Color.lerp(warningBorder, other.warningBorder, t)!,
      warningForeground: Color.lerp(
        warningForeground,
        other.warningForeground,
        t,
      )!,
      errorBackground: Color.lerp(errorBackground, other.errorBackground, t)!,
      errorBorder: Color.lerp(errorBorder, other.errorBorder, t)!,
      errorForeground: Color.lerp(errorForeground, other.errorForeground, t)!,
      cardShadow: Color.lerp(cardShadow, other.cardShadow, t)!,
    );
  }
}

extension AppSemanticColorsX on BuildContext {
  AppSemanticColors get appColors =>
      Theme.of(this).extension<AppSemanticColors>() ?? AppSemanticColors.light;
}

/// Centralized Material 3 theme definitions for Customer Directory.
class AppTheme {
  AppTheme._();

  static const Color primaryIndigo = Color(0xFF4F46E5);
  static const Color primaryIndigoDark = Color(0xFF818CF8);

  static const Color lightBackground = Color(0xFFF8FAFC);
  static const Color lightSurface = Color(0xFFFFFFFF);

  static const Color darkBackground = Color(0xFF000000);
  static const Color darkSurface = Color(0xFF0C0C0E);

  static ThemeData get light => _buildTheme(
    brightness: Brightness.light,
    primary: primaryIndigo,
    onPrimary: Colors.white,
    background: lightBackground,
    surface: lightSurface,
    semantic: AppSemanticColors.light,
  );

  static ThemeData get dark => _buildTheme(
    brightness: Brightness.dark,
    primary: primaryIndigoDark,
    onPrimary: const Color(0xFF1E1B4B),
    background: darkBackground,
    surface: darkSurface,
    semantic: AppSemanticColors.dark,
  );

  static ThemeData _buildTheme({
    required Brightness brightness,
    required Color primary,
    required Color onPrimary,
    required Color background,
    required Color surface,
    required AppSemanticColors semantic,
  }) {
    final isDark = brightness == Brightness.dark;

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: primary,
      onPrimary: onPrimary,
      primaryContainer: semantic.accentSoft,
      onPrimaryContainer: isDark
          ? const Color(0xFFE0E7FF)
          : const Color(0xFF3730A3),
      secondary: isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569),
      onSecondary: isDark ? const Color(0xFF0F172A) : Colors.white,
      secondaryContainer: semantic.subtleSurface,
      onSecondaryContainer: semantic.primaryText,
      error: isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626),
      onError: isDark ? const Color(0xFF450A0A) : Colors.white,
      errorContainer: semantic.errorBackground,
      onErrorContainer: semantic.errorForeground,
      surface: surface,
      onSurface: semantic.primaryText,
      onSurfaceVariant: semantic.mutedText,
      outline: semantic.border,
      outlineVariant: semantic.border,
    );

    final baseTextTheme = ThemeData(
      brightness: brightness,
      useMaterial3: true,
    ).textTheme;

    final textTheme = baseTextTheme
        .copyWith(
          headlineSmall: baseTextTheme.headlineSmall?.copyWith(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
            height: 1.25,
            color: semantic.primaryText,
          ),
          titleLarge: baseTextTheme.titleLarge?.copyWith(
            fontSize: 19,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.35,
            color: semantic.primaryText,
          ),
          titleMedium: baseTextTheme.titleMedium?.copyWith(
            fontSize: 15.5,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.15,
            height: 1.3,
            color: semantic.primaryText,
          ),
          titleSmall: baseTextTheme.titleSmall?.copyWith(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.0,
            color: semantic.secondaryText,
          ),
          bodyMedium: baseTextTheme.bodyMedium?.copyWith(
            fontSize: 14,
            fontWeight: FontWeight.w400,
            height: 1.4,
            color: semantic.secondaryText,
          ),
          bodySmall: baseTextTheme.bodySmall?.copyWith(
            fontSize: 12.5,
            fontWeight: FontWeight.w400,
            height: 1.35,
            color: semantic.mutedText,
          ),
          labelMedium: baseTextTheme.labelMedium?.copyWith(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.1,
            color: semantic.secondaryText,
          ),
          labelSmall: baseTextTheme.labelSmall?.copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
            color: semantic.mutedText,
          ),
        )
        .apply(
          bodyColor: semantic.primaryText,
          displayColor: semantic.primaryText,
        );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: background,
      textTheme: textTheme,
      extensions: [semantic],
      appBarTheme: AppBarTheme(
        backgroundColor: isDark ? Colors.black : surface,
        foregroundColor: semantic.primaryText,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
        systemOverlayStyle: isDark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        shape: Border(bottom: BorderSide(color: semantic.border)),
      ),
      dividerTheme: DividerThemeData(
        color: semantic.border,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark
            ? const Color(0xFF18181B)
            : const Color(0xFF0F172A),
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: const Color(0xFFFAFAFA),
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: isDark
              ? const BorderSide(color: Color(0xFF27272A))
              : BorderSide.none,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          side: BorderSide(color: semantic.border),
          foregroundColor: semantic.primaryText,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: primary,
        linearTrackColor: semantic.subtleSurface,
      ),
    );
  }
}
