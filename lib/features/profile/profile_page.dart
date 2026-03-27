import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_settings.dart';
import '../../core/services/user_provider.dart';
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

    return ListenableBuilder(
      listenable: UserProvider.instance,
      builder: (context, _) {
        final user = UserProvider.instance.userInfo;
        final hasId = UserProvider.instance.hasIdentity;

        final displayName = user?.nameEn ?? 'Ahadu User';
        final displayEmail = user?.email.isNotEmpty == true
            ? user!.email
            : user?.phoneNumber ?? '';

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
                        displayName,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.25,
                        ),
                      ),
                      if (displayEmail.isNotEmpty) ...[
                        SizedBox(height: BrandSpacing.xs),
                        Text(
                          displayEmail,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: BrandSpacing.md),
            // National ID status chip
            _NationalIdBadge(linked: hasId),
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
                  _divider(scheme),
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
                  _divider(scheme),
                  // Fayda / National ID row — shows green verified badge
                  ListTile(
                    leading: Icon(
                      Icons.assignment_ind_outlined,
                      color: hasId ? Colors.green : scheme.primary,
                    ),
                    title: Row(
                      children: [
                        const Text('National ID (Fayda)'),
                        if (hasId) ...[
                          SizedBox(width: BrandSpacing.xs),
                          Icon(
                            Icons.verified_rounded,
                            size: 16,
                            color: Colors.green,
                          ),
                        ],
                      ],
                    ),
                    subtitle: Text(
                      hasId
                          ? 'Linked · ${user?.sub.substring(0, 8)}…'
                          : 'Link, renew, or review your Fayda ID',
                    ),
                    trailing: Icon(
                      hasId
                          ? Icons.check_circle_rounded
                          : Icons.chevron_right_rounded,
                      color: hasId
                          ? Colors.green
                          : scheme.onSurfaceVariant,
                    ),
                    onTap: () =>
                        _profileComingSoon(context, 'Fayda management'),
                  ),
                  _divider(scheme),
                  ListTile(
                    leading:
                        Icon(Icons.shield_outlined, color: scheme.primary),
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
                  _divider(scheme),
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
                    onTap: () =>
                        _profileComingSoon(context, 'Notifications'),
                  ),
                  _divider(scheme),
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
                    onTap: () =>
                        _profileComingSoon(context, 'Help & support'),
                  ),
                  _divider(scheme),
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
                  _divider(scheme),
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
                  _divider(scheme),
                  ListTile(
                    leading:
                        Icon(Icons.logout_rounded, color: scheme.error),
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
      },
    );
  }

  Widget _divider(ColorScheme scheme) => Divider(
        height: 1,
        indent: 72,
        color: scheme.outlineVariant.withValues(alpha: 0.35),
      );
}

class _NationalIdBadge extends StatelessWidget {
  const _NationalIdBadge({required this.linked});
  final bool linked;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: BrandSpacing.md,
        vertical: BrandSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: linked
            ? Colors.green.withValues(alpha: 0.12)
            : scheme.errorContainer.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: linked
              ? Colors.green.withValues(alpha: 0.4)
              : scheme.error.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            linked ? Icons.verified_rounded : Icons.warning_amber_rounded,
            size: 18,
            color: linked ? Colors.green : scheme.error,
          ),
          SizedBox(width: BrandSpacing.xs),
          Text(
            linked ? 'National ID linked' : 'National ID not linked',
            style: textTheme.labelMedium?.copyWith(
              color: linked ? Colors.green : scheme.error,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
