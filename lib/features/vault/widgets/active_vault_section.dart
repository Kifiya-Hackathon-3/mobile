import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../theme/brand_spacing.dart';

class _Entry {
  const _Entry({
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final String title;
  final String subtitle;
  final IconData icon;
}

/// Grouped list of active vault items below the new-credential CTA.
class ActiveVaultSection extends StatelessWidget {
  const ActiveVaultSection({super.key});

  static const List<_Entry> _entries = [
    _Entry(
      title: 'Government e-ID',
      subtitle: 'Last used · 2 days ago',
      icon: Icons.badge_outlined,
    ),
    _Entry(
      title: 'Primary wallet key',
      subtitle: 'Rotated · 1 week ago',
      icon: Icons.account_balance_wallet_outlined,
    ),
    _Entry(
      title: 'Secure note · Recovery',
      subtitle: 'Never opened',
      icon: Icons.sticky_note_2_outlined,
    ),
  ];

  void _onOpen(BuildContext context, String title) {
    HapticFeedback.selectionClick();
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('Opening “$title”…'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: BrandSpacing.sm),
          child: Text(
            'ACTIVE VAULT',
            style: theme.textTheme.labelSmall?.copyWith(
              letterSpacing: 0.85,
              fontWeight: FontWeight.w600,
              color: scheme.onSurfaceVariant.withValues(alpha: 0.92),
              height: 1.2,
            ),
          ),
        ),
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
              for (var i = 0; i < _entries.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    indent: 72,
                    endIndent: BrandSpacing.md,
                    color: scheme.outlineVariant.withValues(alpha: 0.35),
                  ),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => _onOpen(context, _entries[i].title),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: BrandSpacing.md,
                        vertical: BrandSpacing.sm,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: scheme.primaryContainer.withValues(
                                alpha: scheme.brightness == Brightness.dark
                                    ? 0.35
                                    : 0.5,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Padding(
                              padding: EdgeInsets.all(BrandSpacing.sm),
                              child: Icon(
                                _entries[i].icon,
                                size: 22,
                                color: scheme.onPrimaryContainer,
                              ),
                            ),
                          ),
                          SizedBox(width: BrandSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _entries[i].title,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: -0.1,
                                  ),
                                ),
                                SizedBox(height: BrandSpacing.xs / 2),
                                Text(
                                  _entries[i].subtitle,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                    height: 1.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: scheme.onSurfaceVariant.withValues(
                              alpha: 0.65,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
