import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../theme/brand_colors.dart';

/// Applies status / navigation bar styles to match [brightness] and brand surfaces.
void applySystemUiForBrightness(Brightness brightness) {
  SystemChrome.setSystemUIOverlayStyle(
    brightness == Brightness.dark ? _darkOverlay : _lightOverlay,
  );
}

/// Uses the host OS light/dark setting (same signal as [ThemeMode.system]).
void applySystemUiForPlatformBrightness() {
  final brightness =
      WidgetsBinding.instance.platformDispatcher.platformBrightness;
  applySystemUiForBrightness(brightness);
}

const _darkOverlay = SystemUiOverlayStyle(
  statusBarBrightness: Brightness.dark,
  statusBarIconBrightness: Brightness.light,
  systemNavigationBarColor: BrandColors.dark,
  systemNavigationBarIconBrightness: Brightness.light,
);

const _lightOverlay = SystemUiOverlayStyle(
  statusBarBrightness: Brightness.light,
  statusBarIconBrightness: Brightness.dark,
  systemNavigationBarColor: BrandColors.light,
  systemNavigationBarIconBrightness: Brightness.dark,
);
