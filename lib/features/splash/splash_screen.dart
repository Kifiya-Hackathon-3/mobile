import 'package:flutter/material.dart';

import '../../theme/brand_spacing.dart';
import 'splash_slide.dart';
import 'widgets/splash_page_indicators.dart';
import 'widgets/splash_slide_page.dart';
import 'widgets/theme_mode_selector.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.themeMode,
    required this.onThemeModeChanged,
    required this.onJoinAhadu,
    required this.onSignIn,
  });

  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final VoidCallback onJoinAhadu;
  final VoidCallback onSignIn;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  static const _slides = <SplashSlide>[
    SplashSlide(
      layout: SplashSlideLayout.appNameHero,
      title: 'Ahadu',
      body:
          'One-Click Identity Wallet. Your data, your control—secure, seamless, next-generation.',
    ),
    SplashSlide(
      icon: Icons.receipt_long_rounded,
      title: 'Identity Vault',
      body:
          'Tamper-proof storage for passports, licenses, and diplomas using advanced encryption.',
    ),
    SplashSlide(
      icon: Icons.fingerprint_rounded,
      title: 'Biometric Lock',
      body: 'Protected by your device\'s most advanced security layers.',
    ),
    SplashSlide(
      icon: Icons.visibility_rounded,
      title: 'Selective Disclosure',
      body: 'Share only what is necessary, nothing more.',
    ),
    SplashSlide(
      icon: Icons.cloud_off_rounded,
      title: 'Your data lives with you',
      body:
          'Your identity remains on your device. Ahadu never stores your personal data on central servers, ensuring true digital sovereignty and ultimate privacy.',
    ),
    SplashSlide(
      icon: Icons.rocket_launch_rounded,
      title: 'Ready when you are',
      body:
          'Open your wallet and take control of your identity—private, portable, and always with you.',
      showGetStarted: true,
    ),
  ];

  final PageController _pageController = PageController();
  int _pageIndex = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _skip() {
    final last = _slides.length - 1;
    if (_pageIndex >= last) return;
    _pageController.animateToPage(
      last,
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
    );
  }

  void _backToIntro() {
    if (_pageIndex == 0) return;
    _pageController.animateToPage(
      0,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);

    final titleStyle = theme.textTheme.headlineSmall?.copyWith(
      fontWeight: FontWeight.w600,
      color: scheme.onSurface,
      height: 1.28,
      letterSpacing: -0.35,
    );
    final bodyStyle = theme.textTheme.bodyLarge?.copyWith(
      color: scheme.onSurfaceVariant,
      height: 1.55,
      fontWeight: FontWeight.w400,
    );

    return Scaffold(
      backgroundColor: scheme.surface,
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              scheme.surface,
              Color.lerp(scheme.surface, scheme.primary, 0.045)!,
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  BrandSpacing.lg,
                  BrandSpacing.md,
                  BrandSpacing.lg,
                  BrandSpacing.sm,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: _pageIndex < _slides.length - 1
                            ? TextButton(
                                onPressed: _skip,
                                style: TextButton.styleFrom(
                                  foregroundColor: scheme.secondary,
                                  padding: EdgeInsets.symmetric(
                                    horizontal: BrandSpacing.sm,
                                    vertical: BrandSpacing.xs,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: Text(
                                  'Skip',
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: scheme.secondary,
                                  ),
                                ),
                              )
                            : TextButton(
                                onPressed: _backToIntro,
                                style: TextButton.styleFrom(
                                  foregroundColor: scheme.secondary,
                                  padding: EdgeInsets.symmetric(
                                    horizontal: BrandSpacing.sm,
                                    vertical: BrandSpacing.xs,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: Text(
                                  'Back to intro',
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: scheme.secondary,
                                  ),
                                ),
                              ),
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: ThemeModeSelector(
                        themeMode: widget.themeMode,
                        onChanged: widget.onThemeModeChanged,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  onPageChanged: (i) => setState(() => _pageIndex = i),
                  itemCount: _slides.length,
                  itemBuilder: (context, index) {
                    final slide = _slides[index];
                    return SplashSlidePage(
                      icon: slide.icon,
                      title: slide.title,
                      tagline: slide.tagline,
                      body: slide.body,
                      showProgress: slide.showProgress,
                      showGetStarted: slide.showGetStarted,
                      onJoinAhadu: slide.showGetStarted
                          ? widget.onJoinAhadu
                          : null,
                      onSignIn:
                          slide.showGetStarted ? widget.onSignIn : null,
                      layout: slide.layout,
                      titleStyle: titleStyle,
                      bodyStyle: bodyStyle,
                    );
                  },
                ),
              ),
              if (_pageIndex < _slides.length - 1)
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    BrandSpacing.lg,
                    BrandSpacing.md,
                    BrandSpacing.lg,
                    BrandSpacing.sectionLo - BrandSpacing.md,
                  ),
                  child: Center(
                    child: SplashPageIndicators(
                      count: _slides.length,
                      activeIndex: _pageIndex,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
