import 'package:flutter/material.dart';

import '../../../theme/brand_colors.dart';

/// Compact theme toggle aligned with splash chrome.
class ThemeModeSelector extends StatelessWidget {
  const ThemeModeSelector({
    super.key,
    required this.themeMode,
    required this.onChanged,
  });

  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = themeMode == ThemeMode.dark;

    return Tooltip(
      message: isDark ? 'Switch to light mode' : 'Switch to dark mode',
      waitDuration: const Duration(milliseconds: 450),
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => onChanged(isDark ? ThemeMode.light : ThemeMode.dark),
          customBorder: const CircleBorder(),
          splashColor: BrandColors.secondary.withValues(alpha: 0.12),
          highlightColor: BrandColors.secondary.withValues(alpha: 0.06),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: scheme.outline.withValues(alpha: 0.18)),
              color: scheme.surfaceContainerHighest.withValues(alpha: 0.65),
            ),
            child: Icon(
              isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
              size: 22,
              color: scheme.secondary,
            ),
          ),
        ),
      ),
    );
  }
}
