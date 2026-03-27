/// Spacing from [BRAND_GUIDELINES.md](../../BRAND_GUIDELINES.md) — 4px grid.
abstract final class BrandSpacing {
  BrandSpacing._();

  /// Base unit (4px). All spacing should be `n * u`.
  static const double u = 4;

  static const double xs = 2 * u; // 8
  /// Between related elements (12px).
  static const double sm = 3 * u;
  /// Component inner padding — lower end (16px).
  static const double md = 4 * u;
  /// Component inner padding — upper end (24px).
  static const double lg = 6 * u;
  static const double xl = 8 * u;

  /// Major section spacing — lower end (48px).
  static const double sectionLo = 12 * u;
  /// Major section spacing — upper end (64px).
  static const double sectionHi = 16 * u;
}
