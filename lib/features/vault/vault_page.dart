import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/services/credential_provider.dart';
import '../../core/services/user_provider.dart';
import '../../theme/brand_spacing.dart';
import 'new_credential_page.dart';
import 'request_verification_page.dart';
import 'widgets/active_vault_section.dart';
import 'widgets/ahadu_card.dart';

/// Vault tab: credentials list entry points.
class VaultPage extends StatelessWidget {
  const VaultPage({super.key});

  void _onNewCredential(BuildContext context) {
    HapticFeedback.lightImpact();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const NewCredentialPage(),
      ),
    );
  }

  void _onRequestVerification(BuildContext context) {
    HapticFeedback.lightImpact();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const RequestVerificationPage(),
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
        SizedBox(height: BrandSpacing.md),

        // ── STAT CHIPS ROW ──────────────────────────────────────────────────
        ListenableBuilder(
          listenable: Listenable.merge([
            CredentialProvider.instance,
            UserProvider.instance,
          ]),
          builder: (context, _) {
            final count = CredentialProvider.instance.credentials.length;
            final hasIdentity = UserProvider.instance.hasIdentity;
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _StatChip(
                    icon: Icons.key_rounded,
                    label: '$count credential${count == 1 ? '' : 's'}',
                  ),
                  SizedBox(width: BrandSpacing.xs),
                  const _StatChip(
                    icon: Icons.lock_rounded,
                    label: 'Vault secured',
                  ),
                  SizedBox(width: BrandSpacing.xs),
                  _StatChip(
                    icon: hasIdentity
                        ? Icons.verified_user_rounded
                        : Icons.pending_rounded,
                    label: hasIdentity ? 'ID linked' : 'ID pending',
                    highlight: hasIdentity,
                  ),
                ],
              ),
            );
          },
        ),
        SizedBox(height: BrandSpacing.lg),

        // ── QUICK ACTION BUTTONS ────────────────────────────────────────────
        SizedBox(
          height: 100,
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
                        subtitle: 'Store a key, token, or note',
                        icon: Icons.key_rounded,
                        gradientColors: [
                          scheme.primaryContainer.withValues(
                            alpha: scheme.brightness == Brightness.dark
                                ? 0.55
                                : 0.75,
                          ),
                          scheme.primaryContainer.withValues(
                            alpha: scheme.brightness == Brightness.dark
                                ? 0.3
                                : 0.45,
                          ),
                        ],
                        foregroundColor: scheme.onPrimaryContainer,
                        borderColor: scheme.primary.withValues(alpha: 0.2),
                        onPressed: () => _onNewCredential(context),
                      ),
                    ),
                  ),
                  SizedBox(width: BrandSpacing.md),
                  Expanded(
                    child: SizedBox.expand(
                      child: _VaultQuickActionButton(
                        title: 'Request verification',
                        subtitle: 'Request from an issuer',
                        icon: Icons.verified_user_outlined,
                        gradientColors: [
                          scheme.secondaryContainer.withValues(
                            alpha: scheme.brightness == Brightness.dark
                                ? 0.55
                                : 0.75,
                          ),
                          scheme.secondaryContainer.withValues(
                            alpha: scheme.brightness == Brightness.dark
                                ? 0.3
                                : 0.45,
                          ),
                        ],
                        foregroundColor: scheme.onSecondaryContainer,
                        borderColor: scheme.secondary.withValues(alpha: 0.2),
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

// ── Stat Chip ──────────────────────────────────────────────────────────────

class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.icon,
    required this.label,
    this.highlight = false,
  });

  final IconData icon;
  final String label;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final bg = highlight
        ? scheme.primaryContainer.withValues(alpha: 0.55)
        : scheme.surfaceContainerHighest;
    final fg = highlight ? scheme.onPrimaryContainer : scheme.onSurfaceVariant;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: BrandSpacing.md,
          vertical: BrandSpacing.xs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: fg),
            SizedBox(width: BrandSpacing.xs),
            Text(
              label,
              style: textTheme.labelSmall?.copyWith(
                color: fg,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Quick Action Button ────────────────────────────────────────────────────

class _VaultQuickActionButton extends StatelessWidget {
  const _VaultQuickActionButton({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.gradientColors,
    required this.foregroundColor,
    required this.borderColor,
    required this.onPressed,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final List<Color> gradientColors;
  final Color foregroundColor;
  final Color borderColor;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          onPressed();
        },
        borderRadius: BorderRadius.circular(5 * BrandSpacing.u),
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: gradientColors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(5 * BrandSpacing.u),
            border: Border.all(color: borderColor),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: BrandSpacing.sm,
              vertical: BrandSpacing.sm,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(icon, size: 28, color: foregroundColor),
                SizedBox(height: 2),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.12,
                    height: 1.2,
                    color: foregroundColor,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: foregroundColor.withValues(alpha: 0.75),
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
