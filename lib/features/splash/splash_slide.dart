import 'package:flutter/material.dart';

enum SplashSlideLayout {
  /// Icon, title, and body — default onboarding copy.
  standard,

  /// Centered app name only (Raleway display + primary), per brand hero treatment.
  appNameHero,
}

class SplashSlide {
  const SplashSlide({
    this.icon,
    required this.title,
    this.body = '',
    this.tagline,
    this.showProgress = false,
    this.showGetStarted = false,
    this.layout = SplashSlideLayout.standard,
  }) : assert(
         layout != SplashSlideLayout.standard || icon != null,
         'Standard slides require an icon.',
       );

  final IconData? icon;
  final String title;
  final String body;

  /// Shown under [title] on [SplashSlideLayout.appNameHero] (e.g. product line).
  final String? tagline;
  final bool showProgress;
  final bool showGetStarted;
  final SplashSlideLayout layout;
}
