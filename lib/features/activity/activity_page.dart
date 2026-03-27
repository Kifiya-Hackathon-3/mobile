import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/brand_spacing.dart';

class _ActivityItem {
  const _ActivityItem({
    required this.kindLabel,
    required this.title,
    required this.subtitle,
    required this.meta,
    required this.icon,
  });

  final String kindLabel;
  final String title;
  final String subtitle;
  final String meta;
  final IconData icon;
}

/// Activity feed: timeline-style cards (e.g. shared identity).
class ActivityPage extends StatelessWidget {
  const ActivityPage({super.key});

  static const List<_ActivityItem> _items = [
    _ActivityItem(
      kindLabel: 'Shared identity',
      title: 'Government e-ID',
      subtitle:
          'You shared 2 attributes with Addis Credit SC — name and ID number only.',
      meta: 'Today · 9:41 AM',
      icon: Icons.share_rounded,
    ),
    _ActivityItem(
      kindLabel: 'Shared identity',
      title: 'Employment certificate',
      subtitle:
          'Selective disclosure to Ethio Telecom HR portal. Expires in 48 hours.',
      meta: 'Yesterday · 4:12 PM',
      icon: Icons.badge_outlined,
    ),
    _ActivityItem(
      kindLabel: 'Verification',
      title: 'Age check',
      subtitle:
          'Confirmed “over 18” to Laki Lounge without revealing birth date.',
      meta: 'Mon · 8:03 PM',
      icon: Icons.verified_user_outlined,
    ),
  ];

  void _onCardTap(BuildContext context, _ActivityItem item) {
    HapticFeedback.selectionClick();
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('Details for “${item.title}” — coming soon.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
        Text(
          'Identity shares and verifications appear here.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            height: 1.4,
          ),
        ),
        SizedBox(height: BrandSpacing.lg),
        for (var i = 0; i < _items.length; i++) ...[
          if (i > 0) SizedBox(height: BrandSpacing.md),
          _ActivityListCard(
            item: _items[i],
            onTap: () => _onCardTap(context, _items[i]),
          ),
        ],
      ],
    );
  }
}

class _ActivityListCard extends StatelessWidget {
  const _ActivityListCard({required this.item, required this.onTap});

  final _ActivityItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Material(
      color: scheme.surfaceContainerHighest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.45)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(BrandSpacing.md + BrandSpacing.xs),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer.withValues(
                        alpha: scheme.brightness == Brightness.dark
                            ? 0.35
                            : 0.5,
                      ),
                      borderRadius: BorderRadius.circular(BrandSpacing.sm),
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(BrandSpacing.sm),
                      child: Icon(
                        item.icon,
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
                          item.kindLabel.toUpperCase(),
                          style: theme.textTheme.labelSmall?.copyWith(
                            letterSpacing: 0.65,
                            fontWeight: FontWeight.w700,
                            color: scheme.secondary,
                            height: 1.1,
                          ),
                        ),
                        SizedBox(height: BrandSpacing.xs),
                        Text(
                          item.title,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.1,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.65),
                  ),
                ],
              ),
              SizedBox(height: BrandSpacing.sm),
              Text(
                item.subtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              SizedBox(height: BrandSpacing.sm),
              Text(
                item.meta,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.75),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
