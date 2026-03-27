import 'package:flutter/material.dart';

import '../../../theme/brand_spacing.dart';

/// Pill track with dot indicators — calmer than raw dots on the background.
class SplashPageIndicators extends StatelessWidget {
  const SplashPageIndicators({
    super.key,
    required this.count,
    required this.activeIndex,
  });

  final int count;
  final int activeIndex;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: BrandSpacing.md + BrandSpacing.xs,
          vertical: BrandSpacing.sm,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(count, (i) {
            final active = i == activeIndex;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              margin: EdgeInsets.symmetric(horizontal: BrandSpacing.xs),
              width: active ? 24 : 6,
              height: 6,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(3),
                color: active
                    ? scheme.secondary
                    : scheme.onSurface.withValues(alpha: 0.22),
              ),
            );
          }),
        ),
      ),
    );
  }
}
