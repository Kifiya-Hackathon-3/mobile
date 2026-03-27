import 'package:flutter/material.dart';

import 'brand_colors.dart';
import 'brand_spacing.dart';
import 'brand_typography.dart';

abstract final class AppTheme {
  static ThemeData get light {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: BrandColors.primary,
      brightness: Brightness.light,
    ).copyWith(
      primary: BrandColors.primary,
      onPrimary: BrandColors.light,
      primaryContainer: BrandColors.primary.withValues(alpha: 0.18),
      onPrimaryContainer: BrandColors.dark,
      secondary: BrandColors.secondary,
      onSecondary: BrandColors.dark,
      secondaryContainer: BrandColors.secondary.withValues(alpha: 0.22),
      onSecondaryContainer: BrandColors.dark,
      surface: BrandColors.light,
      onSurface: BrandColors.dark,
      onSurfaceVariant: BrandColors.dark.withValues(alpha: 0.68),
      outline: BrandColors.primary.withValues(alpha: 0.35),
    );

    final textTheme = BrandTypography.textTheme(
      colorScheme: colorScheme,
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      textTheme: textTheme,
      scaffoldBackgroundColor: BrandColors.light,
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: BrandColors.secondary,
      ),
      appBarTheme: _appBarTheme(colorScheme),
      navigationBarTheme: _navigationBarTheme(colorScheme, textTheme),
    );
  }

  static ThemeData get dark {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: BrandColors.primary,
      brightness: Brightness.dark,
    ).copyWith(
      primary: BrandColors.primary,
      onPrimary: BrandColors.light,
      primaryContainer: BrandColors.primary.withValues(alpha: 0.42),
      onPrimaryContainer: BrandColors.light,
      secondary: BrandColors.secondary,
      onSecondary: BrandColors.dark,
      secondaryContainer: BrandColors.secondary.withValues(alpha: 0.28),
      onSecondaryContainer: BrandColors.light,
      surface: BrandColors.dark,
      onSurface: BrandColors.light,
      onSurfaceVariant: BrandColors.light.withValues(alpha: 0.70),
      outline: BrandColors.primary.withValues(alpha: 0.45),
    );

    final textTheme = BrandTypography.textTheme(
      colorScheme: colorScheme,
      brightness: Brightness.dark,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      textTheme: textTheme,
      scaffoldBackgroundColor: BrandColors.dark,
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: BrandColors.secondary,
      ),
      appBarTheme: _appBarTheme(colorScheme),
      navigationBarTheme: _navigationBarTheme(colorScheme, textTheme),
    );
  }

  static AppBarTheme _appBarTheme(ColorScheme colorScheme) {
    return AppBarTheme(
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      backgroundColor: colorScheme.surface,
      foregroundColor: colorScheme.onSurface,
      centerTitle: false,
      titleSpacing: BrandSpacing.md,
    );
  }

  /// Bottom nav: Kifiya brand secondary (orange) marks selection.
  static NavigationBarThemeData _navigationBarTheme(
    ColorScheme colorScheme,
    TextTheme textTheme,
  ) {
    final labelBase = (textTheme.titleSmall ?? textTheme.labelMedium ?? const TextStyle())
        .copyWith(
      fontSize: 11,
      letterSpacing: 0.15,
      height: 1.15,
      fontWeight: FontWeight.w500,
    );

    final kifiyaMark = BrandColors.secondary;
    final kifiyaPill = BrandColors.secondary.withValues(
      alpha: colorScheme.brightness == Brightness.dark ? 0.34 : 0.20,
    );

    return NavigationBarThemeData(
      height: 70,
      elevation: 0,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      backgroundColor: colorScheme.surface,
      indicatorColor: kifiyaPill,
      indicatorShape: const StadiumBorder(),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          color: selected
              ? kifiyaMark
              : colorScheme.onSurfaceVariant.withValues(alpha: 0.88),
          size: 24,
        );
      }),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return labelBase.copyWith(
          color: selected
              ? kifiyaMark
              : colorScheme.onSurfaceVariant,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        );
      }),
    );
  }
}
