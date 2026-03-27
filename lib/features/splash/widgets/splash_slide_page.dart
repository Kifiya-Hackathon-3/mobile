import 'package:flutter/material.dart';

import '../../../theme/brand_spacing.dart';
import '../splash_slide.dart';
import 'splash_hero_slide.dart';

/// One full-width page in the horizontal splash carousel.
class SplashSlidePage extends StatelessWidget {
  const SplashSlidePage({
    super.key,
    this.icon,
    required this.title,
    this.tagline,
    required this.body,
    required this.showProgress,
    this.showGetStarted = false,
    this.onJoinAhadu,
    this.onSignIn,
    required this.layout,
    required this.titleStyle,
    required this.bodyStyle,
  });

  final IconData? icon;
  final String title;
  final String? tagline;
  final String body;
  final bool showProgress;
  final bool showGetStarted;
  final VoidCallback? onJoinAhadu;
  final VoidCallback? onSignIn;
  final SplashSlideLayout layout;
  final TextStyle? titleStyle;
  final TextStyle? bodyStyle;

  @override
  Widget build(BuildContext context) {
    if (layout == SplashSlideLayout.appNameHero) {
      return SplashHeroSlide(title: title, tagline: tagline, body: body);
    }

    final scheme = Theme.of(context).colorScheme;

    if (showGetStarted &&
        onJoinAhadu != null &&
        onSignIn != null) {
      return _FinalSlideLayout(
        scheme: scheme,
        titleStyle: titleStyle,
        bodyStyle: bodyStyle,
        icon: icon!,
        title: title,
        body: body,
        onJoinAhadu: onJoinAhadu!,
        onSignIn: onSignIn!,
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 8 * BrandSpacing.u),
              child: _SlideMainBlock(
                scheme: scheme,
                icon: icon!,
                title: title,
                body: body,
                titleStyle: titleStyle,
                bodyStyle: bodyStyle,
                showProgress: showProgress,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SlideMainBlock extends StatelessWidget {
  const _SlideMainBlock({
    required this.scheme,
    required this.icon,
    required this.title,
    required this.body,
    required this.titleStyle,
    required this.bodyStyle,
    required this.showProgress,
  });

  final ColorScheme scheme;
  final IconData icon;
  final String title;
  final String body;
  final TextStyle? titleStyle;
  final TextStyle? bodyStyle;
  final bool showProgress;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: _SlideIcon(scheme: scheme, icon: icon),
        ),
        SizedBox(height: BrandSpacing.sectionLo - BrandSpacing.sm),
        Text(title, textAlign: TextAlign.center, style: titleStyle),
        SizedBox(height: BrandSpacing.md),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Text(body, textAlign: TextAlign.center, style: bodyStyle),
          ),
        ),
        if (showProgress) ...[
          SizedBox(height: BrandSpacing.sectionLo),
          Center(
            child: SizedBox(
              width: 7 * BrandSpacing.u,
              height: 7 * BrandSpacing.u,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: scheme.secondary,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _FinalSlideLayout extends StatelessWidget {
  const _FinalSlideLayout({
    required this.scheme,
    required this.titleStyle,
    required this.bodyStyle,
    required this.icon,
    required this.title,
    required this.body,
    required this.onJoinAhadu,
    required this.onSignIn,
  });

  final ColorScheme scheme;
  final TextStyle? titleStyle;
  final TextStyle? bodyStyle;
  final IconData icon;
  final String title;
  final String body;
  final VoidCallback onJoinAhadu;
  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 8 * BrandSpacing.u),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, innerConstraints) {
                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: innerConstraints.maxHeight,
                    ),
                    child: Center(
                      child: _SlideMainBlock(
                        scheme: scheme,
                        icon: icon,
                        title: title,
                        body: body,
                        titleStyle: titleStyle,
                        bodyStyle: bodyStyle,
                        showProgress: false,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: EdgeInsets.only(
              top: BrandSpacing.lg,
              bottom: BrandSpacing.sectionLo,
            ),
            child: Align(
              alignment: Alignment.center,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButton(
                      onPressed: onJoinAhadu,
                      style: FilledButton.styleFrom(
                        backgroundColor: scheme.secondary,
                        foregroundColor: scheme.onSecondary,
                        elevation: 0,
                        minimumSize: const Size.fromHeight(52),
                        padding: EdgeInsets.symmetric(
                          vertical: BrandSpacing.md,
                          horizontal: BrandSpacing.lg,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4 * BrandSpacing.u),
                        ),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'Join Ahadu',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(
                                color: scheme.onSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ),
                    ),
                    SizedBox(height: BrandSpacing.sm),
                    TextButton(
                      onPressed: onSignIn,
                      style: TextButton.styleFrom(
                        foregroundColor: scheme.secondary,
                        minimumSize: const Size.fromHeight(48),
                      ),
                      child: Text(
                        'Sign in',
                        style:
                            Theme.of(context).textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: scheme.secondary,
                                ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SlideIcon extends StatelessWidget {
  const _SlideIcon({required this.scheme, required this.icon});

  final ColorScheme scheme;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: scheme.primary.withValues(alpha: 0.14),
            blurRadius: 28,
            offset: const Offset(0, 12),
            spreadRadius: -4,
          ),
        ],
      ),
      child: Container(
        width: 104,
        height: 104,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              scheme.primary.withValues(alpha: 0.14),
              scheme.primary.withValues(alpha: 0.28),
            ],
          ),
          border: Border.all(color: scheme.outline.withValues(alpha: 0.14)),
        ),
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: scheme.surface.withValues(alpha: 0.65),
          ),
          child: Icon(icon, size: 48, color: scheme.secondary),
        ),
      ),
    );
  }
}
