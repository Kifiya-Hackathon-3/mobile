import 'package:flutter/material.dart';

import '../../app/app_settings.dart';
import '../../dev/android_emulator_host.dart';
import '../../dev/start_android_emulator_card.dart';
import '../../theme/brand_spacing.dart';
import 'widgets/settings_section.dart';

/// Settings tab: appearance, theme mode, and developer tools.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final app = AppSettings.of(context);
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
        SettingsSection(
          title: 'Appearance',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Theme',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.1,
                ),
              ),
              SizedBox(height: BrandSpacing.xs),
              Text(
                'Use light or dark colors, or follow your system setting.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              SizedBox(height: BrandSpacing.lg),
              SegmentedButton<ThemeMode>(
                emptySelectionAllowed: false,
                showSelectedIcon: false,
                style: SegmentedButton.styleFrom(
                  padding: EdgeInsets.symmetric(
                    horizontal: BrandSpacing.sm,
                    vertical: BrandSpacing.sm,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
                segments: const [
                  ButtonSegment<ThemeMode>(
                    value: ThemeMode.light,
                    icon: Icon(Icons.light_mode_outlined, size: 18),
                    label: Text('Light'),
                  ),
                  ButtonSegment<ThemeMode>(
                    value: ThemeMode.dark,
                    icon: Icon(Icons.dark_mode_outlined, size: 18),
                    label: Text('Dark'),
                  ),
                  ButtonSegment<ThemeMode>(
                    value: ThemeMode.system,
                    icon: Icon(Icons.brightness_auto_outlined, size: 18),
                    label: Text('System'),
                  ),
                ],
                selected: {app.themeMode},
                onSelectionChanged: (next) {
                  if (next.isNotEmpty) {
                    app.onThemeModeChanged(next.first);
                  }
                },
              ),
            ],
          ),
        ),
        if (canStartAndroidEmulatorFromHost) ...[
          SizedBox(height: BrandSpacing.sectionLo),
          SettingsSection(
            title: 'Developer tools',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Android emulator',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.1,
                  ),
                ),
                SizedBox(height: BrandSpacing.xs),
                Text(
                  'Starts the configured AVD using your Flutter SDK. '
                  'Flutter must be available on PATH for the process that launches this app.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.45,
                  ),
                ),
                SizedBox(height: BrandSpacing.lg),
                const StartAndroidEmulatorCard(),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
