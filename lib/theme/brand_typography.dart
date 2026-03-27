import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Typography from [BRAND_GUIDELINES.md](../../BRAND_GUIDELINES.md):
/// **Montserrat** — body, labels, UI copy; **Raleway** — display, headlines, titles / nav.
abstract final class BrandTypography {
  BrandTypography._();

  static TextTheme textTheme({
    required ColorScheme colorScheme,
    required Brightness brightness,
  }) {
    final base = ThemeData(brightness: brightness, useMaterial3: true).textTheme;

    final montserrat = GoogleFonts.montserratTextTheme(base).apply(
      bodyColor: colorScheme.onSurface,
      displayColor: colorScheme.onSurface,
    );
    final raleway = GoogleFonts.ralewayTextTheme(base);

    return montserrat.copyWith(
      displayLarge: raleway.displayLarge,
      displayMedium: raleway.displayMedium,
      displaySmall: raleway.displaySmall,
      headlineLarge: raleway.headlineLarge,
      headlineMedium: raleway.headlineMedium,
      headlineSmall: raleway.headlineSmall,
      titleLarge: raleway.titleLarge,
      titleMedium: raleway.titleMedium,
      titleSmall: raleway.titleSmall,
    );
  }
}
