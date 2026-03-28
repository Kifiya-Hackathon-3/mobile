import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/models/vault_credential.dart';
import '../../../core/services/credential_provider.dart';
import '../../../theme/brand_spacing.dart';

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

void showCredentialDetail(BuildContext context, VaultCredential credential) {
  final hasImage = credential.artifactType == 'image' &&
      credential.artifactData != null &&
      credential.artifactData!.isNotEmpty;
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      if (hasImage) {
        final height = MediaQuery.sizeOf(ctx).height * 0.88;
        return SizedBox(
          height: height,
          child: _CredentialDetailSheet(credential: credential),
        );
      }
      return _CredentialDetailSheet(credential: credential);
    },
  );
}

class _CredentialDetailSheet extends StatefulWidget {
  const _CredentialDetailSheet({required this.credential});
  final VaultCredential credential;

  @override
  State<_CredentialDetailSheet> createState() => _CredentialDetailSheetState();
}

class _CredentialDetailSheetState extends State<_CredentialDetailSheet> {
  bool _tokenVisible = false;

  void _confirmDelete() {
    final scheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete credential?'),
        content: Text(
            '"${widget.credential.name}" will be permanently removed from your vault.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: scheme.error,
              foregroundColor: scheme.onError,
            ),
            onPressed: () async {
              Navigator.of(ctx).pop();
              await CredentialProvider.instance.delete(widget.credential.id);
              if (context.mounted) Navigator.of(context).pop();
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final c = widget.credential;
    final icon = _iconForName(c.iconName);

    Uint8List? imageBytes;
    if (c.artifactType == 'image' && c.artifactData != null) {
      try {
        imageBytes = base64Decode(c.artifactData!);
      } catch (_) {}
    }

    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom +
            MediaQuery.viewPaddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag handle
          Center(
            child: Padding(
              padding: EdgeInsets.only(top: BrandSpacing.sm),
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: scheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ),

          // Header row
          Padding(
            padding: EdgeInsets.fromLTRB(
              BrandSpacing.md,
              BrandSpacing.md,
              BrandSpacing.xs,
              BrandSpacing.xs,
            ),
            child: Row(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer.withValues(
                      alpha: scheme.brightness == Brightness.dark ? 0.35 : 0.5,
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(BrandSpacing.sm + 2),
                    child: Icon(icon, size: 26, color: scheme.onPrimaryContainer),
                  ),
                ),
                SizedBox(width: BrandSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        c.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                        ),
                      ),
                      if (c.description.isNotEmpty) ...[
                        SizedBox(height: 2),
                        Text(
                          c.description,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.delete_outline_rounded, color: scheme.error),
                  tooltip: 'Delete',
                  onPressed: _confirmDelete,
                ),
              ],
            ),
          ),

          Divider(
            height: 1,
            indent: BrandSpacing.md,
            endIndent: BrandSpacing.md,
            color: scheme.outlineVariant.withValues(alpha: 0.4),
          ),

          // Body
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                BrandSpacing.md,
                BrandSpacing.md,
                BrandSpacing.md,
                BrandSpacing.lg,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Created date
                  _InfoRow(
                    label: 'Created',
                    value: _formatDate(c.createdAt),
                    scheme: scheme,
                    theme: theme,
                  ),

                  // Note
                  if (c.note != null && c.note!.isNotEmpty) ...[
                    SizedBox(height: BrandSpacing.sm),
                    _InfoRow(
                      label: 'Note',
                      value: c.note!,
                      scheme: scheme,
                      theme: theme,
                    ),
                  ],

                  // Artifact
                  if (c.artifactType == 'token' &&
                      c.artifactData != null &&
                      c.artifactData!.isNotEmpty) ...[
                    SizedBox(height: BrandSpacing.md),
                    _TokenArtifact(
                      token: c.artifactData!,
                      visible: _tokenVisible,
                      onToggle: () =>
                          setState(() => _tokenVisible = !_tokenVisible),
                      scheme: scheme,
                      theme: theme,
                    ),
                  ],

                  if (c.artifactType == 'image' && imageBytes != null) ...[
                    SizedBox(height: BrandSpacing.md),
                    _label('Image', scheme, theme),
                    SizedBox(height: BrandSpacing.xs),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.memory(
                        imageBytes,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const _ImageError(),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Helpers ────────────────────────────────────────────────────────────────

Widget _label(String text, ColorScheme scheme, ThemeData theme) {
  return Text(
    text.toUpperCase(),
    style: theme.textTheme.labelSmall?.copyWith(
      letterSpacing: 0.8,
      fontWeight: FontWeight.w600,
      color: scheme.onSurfaceVariant.withValues(alpha: 0.75),
    ),
  );
}

String _formatDate(DateTime dt) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  final h = dt.hour.toString().padLeft(2, '0');
  final m = dt.minute.toString().padLeft(2, '0');
  return '${dt.day} ${months[dt.month - 1]} ${dt.year}, $h:$m';
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    required this.scheme,
    required this.theme,
  });

  final String label;
  final String value;
  final ColorScheme scheme;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(label, scheme, theme),
        SizedBox(height: 4),
        Text(
          value,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurface,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}

class _TokenArtifact extends StatelessWidget {
  const _TokenArtifact({
    required this.token,
    required this.visible,
    required this.onToggle,
    required this.scheme,
    required this.theme,
  });

  final String token;
  final bool visible;
  final VoidCallback onToggle;
  final ColorScheme scheme;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label('Token / Secret', scheme, theme),
        SizedBox(height: BrandSpacing.xs),
        DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: 0.45),
            ),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: BrandSpacing.md,
              vertical: BrandSpacing.sm,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    visible ? token : '•' * token.length.clamp(0, 32),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontFamily: 'monospace',
                      letterSpacing: visible ? 0.5 : 2,
                      color: scheme.onSurface,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  icon: Icon(
                    visible
                        ? Icons.visibility_off_rounded
                        : Icons.visibility_rounded,
                    size: 20,
                    color: scheme.onSurfaceVariant,
                  ),
                  tooltip: visible ? 'Hide' : 'Show',
                  onPressed: onToggle,
                  visualDensity: VisualDensity.compact,
                ),
                IconButton(
                  icon: Icon(Icons.copy_rounded,
                      size: 20, color: scheme.onSurfaceVariant),
                  tooltip: 'Copy',
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: token));
                    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                      const SnackBar(
                        behavior: SnackBarBehavior.floating,
                        content: Text('Token copied to clipboard'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ImageError extends StatelessWidget {
  const _ImageError();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      height: 120,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: Icon(Icons.broken_image_rounded,
            color: scheme.onSurfaceVariant, size: 40),
      ),
    );
  }
}
