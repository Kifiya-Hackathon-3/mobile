import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../settings/widgets/settings_section.dart';
import '../vault/export_import_page.dart';
import '../../theme/brand_spacing.dart';

/// Privacy policy entry points, data portability, and account data controls.
class PrivacyDataPage extends StatelessWidget {
  const PrivacyDataPage({super.key});

  void _comingSoon(BuildContext context, String label) {
    HapticFeedback.selectionClick();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('$label — coming soon.'),
      ),
    );
  }

  Future<void> _confirmDeleteData(BuildContext context) async {
    HapticFeedback.selectionClick();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete local data?'),
        content: const Text(
          'This will remove Ahadu data stored on this device. '
          'Connected account data on servers is not changed until you use backend tools.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              foregroundColor: Theme.of(ctx).colorScheme.onError,
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      _comingSoon(context, 'Delete on-device data');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bottomPad =
        BrandSpacing.sectionHi + MediaQuery.viewPaddingOf(context).bottom;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Privacy & data'),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          BrandSpacing.md,
          BrandSpacing.lg,
          BrandSpacing.md,
          bottomPad,
        ),
        children: [
          Text(
            'Your credentials stay on your device by design. '
            'Choose how you export data, review policy, and reset what this app stores locally.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
          SizedBox(height: BrandSpacing.sectionLo),
          SettingsSection(
            title: 'Policies',
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    Icons.privacy_tip_outlined,
                    color: scheme.primary,
                  ),
                  title: const Text('Privacy policy'),
                  subtitle: const Text('How Ahadu uses and protects your information'),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.65),
                  ),
                  onTap: () => _comingSoon(context, 'Privacy policy'),
                ),
                Divider(
                  height: 1,
                  color: scheme.outlineVariant.withValues(alpha: 0.35),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    Icons.description_outlined,
                    color: scheme.primary,
                  ),
                  title: const Text('Terms of service'),
                  subtitle: const Text('Rules that apply when you use Ahadu'),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.65),
                  ),
                  onTap: () => _comingSoon(context, 'Terms of service'),
                ),
              ],
            ),
          ),
          SizedBox(height: BrandSpacing.sectionLo),
          SettingsSection(
            title: 'Your data',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Request a copy of data tied to your account, or clear what is stored only on this phone.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.45,
                  ),
                ),
                SizedBox(height: BrandSpacing.md),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    Icons.download_rounded,
                    color: scheme.primary,
                  ),
                  title: const Text('Download my data'),
                  subtitle: const Text('Machine-readable export when backend is connected'),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.65),
                  ),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ExportImportPage(),
                      ),
                    );
                  },
                ),
                Divider(
                  height: 1,
                  color: scheme.outlineVariant.withValues(alpha: 0.35),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    Icons.manage_history_outlined,
                    color: scheme.primary,
                  ),
                  title: const Text('Activity & sharing history'),
                  subtitle: const Text('Review what you disclosed and to whom'),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.65),
                  ),
                  onTap: () => _comingSoon(context, 'Activity history'),
                ),
              ],
            ),
          ),
          SizedBox(height: BrandSpacing.sectionLo),
          SettingsSection(
            title: 'Controls',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Limit optional analytics or marketing when those features are enabled.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.45,
                  ),
                ),
                SizedBox(height: BrandSpacing.md),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    Icons.analytics_outlined,
                    color: scheme.primary,
                  ),
                  title: const Text('Usage analytics'),
                  subtitle: const Text(
                    'Help improve Ahadu with crash-free stats (off by default)',
                  ),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.65),
                  ),
                  onTap: () =>
                      _comingSoon(context, 'Usage analytics preference'),
                ),
                Divider(
                  height: 1,
                  color: scheme.outlineVariant.withValues(alpha: 0.35),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    Icons.mark_email_read_outlined,
                    color: scheme.primary,
                  ),
                  title: const Text('Product updates by email'),
                  subtitle: const Text('Occasional tips and release notes'),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.65),
                  ),
                  onTap: () => _comingSoon(context, 'Email preferences'),
                ),
              ],
            ),
          ),
          SizedBox(height: BrandSpacing.sectionLo),
          SettingsSection(
            title: 'Danger zone',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Removing data here affects this device. Sign out from Profile if you only want to end the session.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.45,
                  ),
                ),
                SizedBox(height: BrandSpacing.md),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    Icons.delete_forever_outlined,
                    color: scheme.error,
                  ),
                  title: Text(
                    'Delete on-device wallet data',
                    style: TextStyle(
                      color: scheme.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    'Clears vault cache and local preferences for Ahadu on this device',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: scheme.error.withValues(alpha: 0.7),
                  ),
                  onTap: () => _confirmDeleteData(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
