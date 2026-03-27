import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../app/branding_assets.dart';
import '../settings/widgets/settings_section.dart';
import '../../theme/brand_spacing.dart';

/// Version, legal links, and open-source licenses.
class AboutThisAppPage extends StatelessWidget {
  const AboutThisAppPage({super.key});

  static const String _tagline =
      'Your portable identity wallet—credentials on your device, shared only when you choose.';

  void _comingSoon(BuildContext context, String label) {
    HapticFeedback.selectionClick();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('$label — coming soon.'),
      ),
    );
  }

  void _openLicenses(BuildContext context, String versionLabel) {
    HapticFeedback.selectionClick();
    showLicensePage(
      context: context,
      applicationName: 'Ahadu',
      applicationVersion: versionLabel,
      applicationLegalese:
          '© ${DateTime.now().year} Ahadu. All rights reserved.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bottomPad =
        BrandSpacing.sectionHi + MediaQuery.viewPaddingOf(context).bottom;

    return Scaffold(
      appBar: AppBar(
        title: const Text('About this app'),
      ),
      body: FutureBuilder<PackageInfo>(
        future: PackageInfo.fromPlatform(),
        builder: (context, snapshot) {
          final info = snapshot.data;
          final versionLabel = info != null
              ? '${info.version} (${info.buildNumber})'
              : (snapshot.hasError ? '—' : '…');
          final versionForLicenses = info != null
              ? '${info.version} (${info.buildNumber})'
              : '1.0.0 (1)';

          return ListView(
            padding: EdgeInsets.fromLTRB(
              BrandSpacing.md,
              BrandSpacing.lg,
              BrandSpacing.md,
              bottomPad,
            ),
            children: [
              Center(
                child: Semantics(
                  label: 'Ahadu logo',
                  child: SvgPicture.asset(
                    BrandingAssets.fullLogoSvg,
                    width: 120,
                    height: 120 * (250 / 205),
                    fit: BoxFit.contain,
                    colorFilter: ColorFilter.mode(
                      scheme.brightness == Brightness.dark
                          ? scheme.onSurface.withValues(alpha: 0.94)
                          : scheme.primary,
                      BlendMode.srcIn,
                    ),
                  ),
                ),
              ),
              SizedBox(height: BrandSpacing.md),
              Text(
                'Ahadu',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
              SizedBox(height: BrandSpacing.xs),
              Text(
                _tagline,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
              SizedBox(height: BrandSpacing.lg),
              Material(
                color: scheme.surfaceContainerHighest,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4 * BrandSpacing.u),
                  side: BorderSide(
                    color: scheme.outlineVariant.withValues(alpha: 0.45),
                  ),
                ),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: BrandSpacing.lg,
                    vertical: BrandSpacing.md + BrandSpacing.xs,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.tag_outlined,
                        size: 20,
                        color: scheme.onSurfaceVariant,
                      ),
                      SizedBox(width: BrandSpacing.sm),
                      Text(
                        'Version $versionLabel',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.1,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (kDebugMode && snapshot.hasError) ...[
                SizedBox(height: BrandSpacing.sm),
                Text(
                  'Could not load package info: ${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.error,
                  ),
                ),
              ],
              SizedBox(height: BrandSpacing.sectionLo),
              SettingsSection(
                title: 'Legal',
                child: Column(
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        Icons.description_outlined,
                        color: scheme.primary,
                      ),
                      title: const Text('Terms of service'),
                      subtitle: const Text('Rules for using Ahadu'),
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        color: scheme.onSurfaceVariant.withValues(alpha: 0.65),
                      ),
                      onTap: () => _comingSoon(context, 'Terms of service'),
                    ),
                    Divider(
                      height: 1,
                      color: scheme.outlineVariant.withValues(alpha: 0.35),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        Icons.privacy_tip_outlined,
                        color: scheme.primary,
                      ),
                      title: const Text('Privacy policy'),
                      subtitle: const Text('How we handle your data'),
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        color: scheme.onSurfaceVariant.withValues(alpha: 0.65),
                      ),
                      onTap: () => _comingSoon(context, 'Privacy policy'),
                    ),
                  ],
                ),
              ),
              SizedBox(height: BrandSpacing.sectionLo),
              SettingsSection(
                title: 'Open source',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Ahadu is built with Flutter and other open-source software.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        height: 1.45,
                      ),
                    ),
                    SizedBox(height: BrandSpacing.md),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        Icons.code_rounded,
                        color: scheme.primary,
                      ),
                      title: const Text('View licenses'),
                      subtitle: const Text('Third-party notices and licenses'),
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        color: scheme.onSurfaceVariant.withValues(alpha: 0.65),
                      ),
                      onTap: () =>
                          _openLicenses(context, versionForLicenses),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
