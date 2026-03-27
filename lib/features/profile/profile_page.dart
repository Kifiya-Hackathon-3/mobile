import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_settings.dart';
import 'about_this_app_page.dart';
import 'account_details_page.dart';
import 'privacy_data_page.dart';
import '../settings/settings_page.dart';
import '../../theme/brand_spacing.dart';

void _profileComingSoon(BuildContext context, String label) {
  HapticFeedback.selectionClick();
  ScaffoldMessenger.maybeOf(context)?.showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      content: Text('$label — coming soon.'),
    ),
  );
}

/// Profile tab: account summary and entry points (e.g. Settings).
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bottomPad =
        BrandSpacing.sectionHi + MediaQuery.viewPaddingOf(context).bottom;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        BrandSpacing.md,
        BrandSpacing.lg,
        BrandSpacing.md,
        bottomPad,
      ),
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: 36,
              backgroundColor: scheme.secondaryContainer.withValues(
                alpha: 0.85,
              ),
              child: Icon(
                Icons.person_rounded,
                size: 40,
                color: scheme.onSecondaryContainer,
              ),
            ),
            SizedBox(width: BrandSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Mr. Natnael',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.25,
                    ),
                  ),
                  SizedBox(height: BrandSpacing.xs),
                  Text(
                    'natnael@example.com',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        SizedBox(height: BrandSpacing.sectionLo),
        Material(
          color: scheme.surfaceContainerHighest,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: scheme.outlineVariant.withValues(alpha: 0.45),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              ListTile(
                leading: Icon(
                  Icons.manage_accounts_outlined,
                  color: scheme.primary,
                ),
                title: const Text('Account details'),
                subtitle: const Text(
                  'Name, email, and recovery options',
                ),
                trailing: Icon(
                  Icons.chevron_right_rounded,
                  color: scheme.onSurfaceVariant,
                ),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (context) => const AccountDetailsPage(),
                    ),
                  );
                },
              ),
              Divider(
                height: 1,
                indent: 72,
                color: scheme.outlineVariant.withValues(alpha: 0.35),
              ),
              ListTile(
                leading: Icon(Icons.tune_rounded, color: scheme.primary),
                title: const Text('Preferences'),
                subtitle: const Text('Theme, developer tools'),
                trailing: Icon(
                  Icons.chevron_right_rounded,
                  color: scheme.onSurfaceVariant,
                ),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (context) => Scaffold(
                        appBar: AppBar(
                          title: const Text('Preferences'),
                        ),
                        body: const SettingsPage(),
                      ),
                    ),
                  );
                },
              ),
              Divider(
                height: 1,
                indent: 72,
                color: scheme.outlineVariant.withValues(alpha: 0.35),
              ),
              ListTile(
                leading: Icon(
                  Icons.assignment_ind_outlined,
                  color: scheme.primary,
                ),
                title: const Text('Fayda management'),
                subtitle: const Text('Link, renew, or review your Fayda ID'),
                trailing: Icon(
                  Icons.chevron_right_rounded,
                  color: scheme.onSurfaceVariant,
                ),
                onTap: () =>
                    _profileComingSoon(context, 'Fayda management'),
              ),
              Divider(
                height: 1,
                indent: 72,
                color: scheme.outlineVariant.withValues(alpha: 0.35),
              ),
              ListTile(
                leading: Icon(Icons.shield_outlined, color: scheme.primary),
                title: const Text('Security'),
                subtitle: const Text(
                  'PIN, biometrics, and trusted devices',
                ),
                trailing: Icon(
                  Icons.chevron_right_rounded,
                  color: scheme.onSurfaceVariant,
                ),
                onTap: () => _profileComingSoon(context, 'Security'),
              ),
              Divider(
                height: 1,
                indent: 72,
                color: scheme.outlineVariant.withValues(alpha: 0.35),
              ),
              ListTile(
                leading: Icon(
                  Icons.notifications_outlined,
                  color: scheme.primary,
                ),
                title: const Text('Notifications'),
                subtitle: const Text(
                  'Shares, verifications, and account alerts',
                ),
                trailing: Icon(
                  Icons.chevron_right_rounded,
                  color: scheme.onSurfaceVariant,
                ),
                onTap: () => _profileComingSoon(context, 'Notifications'),
              ),
              Divider(
                height: 1,
                indent: 72,
                color: scheme.outlineVariant.withValues(alpha: 0.35),
              ),
              ListTile(
                leading: Icon(
                  Icons.help_outline_rounded,
                  color: scheme.primary,
                ),
                title: const Text('Help & support'),
                subtitle: const Text('FAQs, guides, and contact'),
                trailing: Icon(
                  Icons.chevron_right_rounded,
                  color: scheme.onSurfaceVariant,
                ),
                onTap: () => _profileComingSoon(context, 'Help & support'),
              ),
              Divider(
                height: 1,
                indent: 72,
                color: scheme.outlineVariant.withValues(alpha: 0.35),
              ),
              ListTile(
                leading: Icon(
                  Icons.privacy_tip_outlined,
                  color: scheme.primary,
                ),
                title: const Text('Privacy & data'),
                subtitle: const Text(
                  'Policies, downloads, and data controls',
                ),
                trailing: Icon(
                  Icons.chevron_right_rounded,
                  color: scheme.onSurfaceVariant,
                ),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (context) => const PrivacyDataPage(),
                    ),
                  );
                },
              ),
              Divider(
                height: 1,
                indent: 72,
                color: scheme.outlineVariant.withValues(alpha: 0.35),
              ),
              ListTile(
                leading: Icon(
                  Icons.info_outline_rounded,
                  color: scheme.primary,
                ),
                title: const Text('About this app'),
                subtitle: const Text('Version, terms, and licenses'),
                trailing: Icon(
                  Icons.chevron_right_rounded,
                  color: scheme.onSurfaceVariant,
                ),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (context) => const AboutThisAppPage(),
                    ),
                  );
                },
              ),
              Divider(
                height: 1,
                indent: 72,
                color: scheme.outlineVariant.withValues(alpha: 0.35),
              ),
              ListTile(
                leading: Icon(Icons.logout_rounded, color: scheme.error),
                title: Text(
                  'Sign out',
                  style: TextStyle(
                    color: scheme.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Sign out?'),
                      content: const Text(
                        'You will need to sign in again to use your wallet.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('Cancel'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('Sign out'),
                        ),
                      ],
                    ),
                  );
                  if (ok == true && context.mounted) {
                    AppSettings.of(context).onSignOut();
                  }
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}
