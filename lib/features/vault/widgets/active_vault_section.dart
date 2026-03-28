import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/models/vault_credential.dart';
import '../../../core/services/credential_provider.dart';
import '../../../theme/brand_spacing.dart';
import '../all_credentials_page.dart';
import 'credential_detail_sheet.dart';

IconData _iconForName(String? name) {
  switch (name) {
    case 'badge_outlined':
      return Icons.badge_outlined;
    case 'lock_outlined':
      return Icons.lock_outlined;
    case 'sticky_note_2_outlined':
      return Icons.sticky_note_2_outlined;
    case 'account_balance_wallet_outlined':
      return Icons.account_balance_wallet_outlined;
    case 'star_outline_rounded':
      return Icons.star_outline_rounded;
    case 'key_rounded':
    default:
      return Icons.key_rounded;
  }
}

/// Grouped list of active vault items below the new-credential CTA.
class ActiveVaultSection extends StatelessWidget {
  const ActiveVaultSection({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: CredentialProvider.instance,
      builder: (context, _) {
        final all = CredentialProvider.instance.credentials;
        final theme = Theme.of(context);
        final scheme = theme.colorScheme;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 2, bottom: BrandSpacing.sm),
              child: Row(
                children: [
                  Expanded(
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
                  if (all.length > 3)
                    GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const AllCredentialsPage(),
                          ),
                        );
                      },
                      child: Text(
                        'See all ${all.length} →',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.secondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (all.isEmpty)
              Center(
                child: Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(BrandSpacing.lg),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.key_rounded,
                          size: 40,
                          color: scheme.onSurfaceVariant.withValues(alpha: 0.5),
                        ),
                        SizedBox(height: BrandSpacing.sm),
                        Text(
                          'Your vault is empty — tap New Credential to get started',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else ...[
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
                    for (var i = 0; i < all.length && i < 3; i++) ...[
                      if (i > 0)
                        Divider(
                          height: 1,
                          indent: 72,
                          endIndent: BrandSpacing.md,
                          color: scheme.outlineVariant.withValues(alpha: 0.35),
                        ),
                      _CredentialTile(credential: all[i]),
                      if (i < (all.length - 1).clamp(0, 2))
                        SizedBox(height: BrandSpacing.xs),
                    ],
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _CredentialTile extends StatelessWidget {
  const _CredentialTile({required this.credential});
  final VaultCredential credential;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final icon = _iconForName(credential.iconName);

    return Dismissible(
      key: ValueKey(credential.id),
      direction: DismissDirection.endToStart,
      background: ColoredBox(
        color: scheme.error,
        child: Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.only(right: BrandSpacing.md),
            child: Icon(Icons.delete_rounded, color: scheme.onError),
          ),
        ),
      ),
      confirmDismiss: (_) async {
        return showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Delete credential?'),
            content: Text('"${credential.name}" will be permanently removed from your vault.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: scheme.error,
                  foregroundColor: scheme.onError,
                ),
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text('Delete'),
              ),
            ],
          ),
        );
      },
      onDismissed: (_) async {
        final name = credential.name;
        await CredentialProvider.instance.delete(credential.id);
        if (context.mounted) {
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              content: Text('"$name" deleted'),
            ),
          );
        }
      },
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            showCredentialDetail(context, credential);
          },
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
                      alpha: scheme.brightness == Brightness.dark ? 0.35 : 0.5,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(BrandSpacing.sm),
                    child: Icon(
                      icon,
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
                        credential.name,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.1,
                        ),
                      ),
                      SizedBox(height: BrandSpacing.xs / 2),
                      Text(
                        credential.description,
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
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.65),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
