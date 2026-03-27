import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/brand_spacing.dart';
import 'widgets/active_vault_section.dart';
import 'widgets/ahadu_card.dart';

/// Vault tab: credentials list entry points.
class VaultPage extends StatelessWidget {
  const VaultPage({super.key});

  void _onNewCredential(BuildContext context) {
    HapticFeedback.lightImpact();
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      const SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('Add credential — coming soon.'),
      ),
    );
  }

  void _onRequestVerification(BuildContext context) {
    HapticFeedback.lightImpact();
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      const SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('Request verification — coming soon.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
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
        const AhaduCard(),
        SizedBox(height: BrandSpacing.lg),
        // ListView gives unbounded height; Row + stretch needs a bounded cross-axis.
        SizedBox(
          height: 128,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: SizedBox.expand(
                      child: _VaultQuickActionButton(
                        title: 'New credential',
                        icon: Icons.key_rounded,
                        backgroundColor: scheme.primaryContainer.withValues(
                          alpha: scheme.brightness == Brightness.dark
                              ? 0.4
                              : 0.55,
                        ),
                        foregroundColor: scheme.onPrimaryContainer,
                        onPressed: () => _onNewCredential(context),
                      ),
                    ),
                  ),
                  SizedBox(width: BrandSpacing.md),
                  Expanded(
                    child: SizedBox.expand(
                      child: _VaultQuickActionButton(
                        title: 'Request verification',
                        icon: Icons.verified_user_outlined,
                        backgroundColor: scheme.secondaryContainer.withValues(
                          alpha: scheme.brightness == Brightness.dark
                              ? 0.42
                              : 0.65,
                        ),
                        foregroundColor: scheme.onSecondaryContainer,
                        onPressed: () => _onRequestVerification(context),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SizedBox(height: BrandSpacing.sectionLo),
        const ActiveVaultSection(),
      ],
    );
  }
}

class _VaultQuickActionButton extends StatelessWidget {
  const _VaultQuickActionButton({
    required this.title,
    required this.icon,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.onPressed,
  });

  final String title;
  final IconData icon;
  final Color backgroundColor;
  final Color foregroundColor;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        elevation: 0,
        shadowColor: Colors.transparent,
        backgroundColor: backgroundColor,
        foregroundColor: foregroundColor,
        padding: EdgeInsets.symmetric(
          vertical: BrandSpacing.lg,
          horizontal: BrandSpacing.sm,
        ),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(5 * BrandSpacing.u),
        ),
        side: BorderSide(
          color: scheme.outlineVariant.withValues(alpha: 0.4),
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.max,
        children: [
          Icon(icon, size: 30),
          SizedBox(height: BrandSpacing.sm),
          Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: -0.12,
              height: 1.2,
              color: foregroundColor,
            ),
          ),
        ],
      ),
    );
  }
}
