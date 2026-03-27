import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../app/branding_assets.dart';
import '../../../theme/brand_spacing.dart';

/// First splash slide: title, optional tagline, body copy.
class SplashHeroSlide extends StatelessWidget {
  const SplashHeroSlide({
    super.key,
    required this.title,
    this.tagline,
    required this.body,
  });

  final String title;
  final String? tagline;
  final String body;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    final logoTint = scheme.brightness == Brightness.dark
        ? scheme.onSurface.withValues(alpha: 0.94)
        : scheme.primary;

    return LayoutBuilder(
      builder: (context, constraints) {
        final screenH = MediaQuery.sizeOf(context).height;
        final parentH = constraints.maxHeight;
        final h = parentH.isFinite && parentH > 0 ? parentH : screenH;
        final w = constraints.maxWidth.isFinite && constraints.maxWidth > 0
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;

        return SizedBox(
          height: h,
          width: w,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 7 * BrandSpacing.u),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, inner) {
                      return SingleChildScrollView(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: inner.maxHeight,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: double.infinity,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.center,
                                  child: Semantics(
                                    label: title,
                                    child: SvgPicture.asset(
                                      BrandingAssets.fullLogoSvg,
                                      width: 176,
                                      height: 176 * (250 / 205),
                                      fit: BoxFit.contain,
                                      colorFilter: ColorFilter.mode(
                                        logoTint,
                                        BlendMode.srcIn,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              if (tagline != null && tagline!.isNotEmpty) ...[
                                SizedBox(
                                  height: BrandSpacing.sm + BrandSpacing.u,
                                ),
                                Text(
                                  tagline!,
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w500,
                                    color: scheme.primary.withValues(
                                      alpha: 0.88,
                                    ),
                                    height: 1.25,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              ],
                              if (body.isNotEmpty) ...[
                                SizedBox(
                                  height:
                                      BrandSpacing.sectionHi - BrandSpacing.sm,
                                ),
                                Center(
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 400,
                                    ),
                                    child: Text(
                                      body,
                                      textAlign: TextAlign.center,
                                      style: theme.textTheme.bodyLarge
                                          ?.copyWith(
                                            color: scheme.onSurfaceVariant,
                                            height: 1.55,
                                            fontWeight: FontWeight.w400,
                                          ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
