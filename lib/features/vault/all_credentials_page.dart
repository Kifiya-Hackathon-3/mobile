import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/models/vault_credential.dart';
import '../../core/services/credential_provider.dart';
import '../../theme/brand_spacing.dart';
import 'widgets/credential_detail_sheet.dart';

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

class AllCredentialsPage extends StatefulWidget {
  const AllCredentialsPage({super.key});

  @override
  State<AllCredentialsPage> createState() => _AllCredentialsPageState();
}

class _AllCredentialsPageState extends State<AllCredentialsPage> {
  final _searchController = TextEditingController();
  String _query = '';
  final Set<String> _selected = {};
  bool get _selecting => _selected.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() => _query = _searchController.text.trim().toLowerCase());
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<VaultCredential> _filtered(List<VaultCredential> all) {
    if (_query.isEmpty) return all;
    return all.where((c) {
      return c.name.toLowerCase().contains(_query) ||
          c.description.toLowerCase().contains(_query) ||
          (c.note?.toLowerCase().contains(_query) ?? false);
    }).toList();
  }

  void _toggleSelect(String id) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_selected.contains(id)) {
        _selected.remove(id);
      } else {
        _selected.add(id);
      }
    });
  }

  void _clearSelection() => setState(() => _selected.clear());

  void _selectAll(List<VaultCredential> filtered) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_selected.length == filtered.length) {
        _selected.clear();
      } else {
        _selected
          ..clear()
          ..addAll(filtered.map((c) => c.id));
      }
    });
  }

  Future<void> _deleteSelected() async {
    final count = _selected.length;
    final ids = Set<String>.from(_selected);
    final all = CredentialProvider.instance.credentials;
    final deleted = all.where((c) => ids.contains(c.id)).toList();

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete $count credential${count == 1 ? '' : 's'}?'),
        content: Text(
            'This will permanently remove $count item${count == 1 ? '' : 's'} from your vault.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    for (final id in ids) {
      await CredentialProvider.instance.delete(id);
    }
    _clearSelection();

    if (mounted) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('$count credential${count == 1 ? '' : 's'} deleted'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () async {
              for (final c in deleted) {
                await CredentialProvider.instance.add(c);
              }
            },
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return ListenableBuilder(
      listenable: CredentialProvider.instance,
      builder: (context, _) {
        final all = CredentialProvider.instance.credentials;
        final filtered = _filtered(all);
        final allFilteredSelected =
            filtered.isNotEmpty && _selected.length == filtered.length;

        return Scaffold(
          backgroundColor: scheme.surface,
          appBar: AppBar(
            backgroundColor: scheme.surface,
            scrolledUnderElevation: 0,
            elevation: 0,
            title: _selecting
                ? Text(
                    '${_selected.length} selected',
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  )
                : const Text('All Credentials'),
            leading: _selecting
                ? IconButton(
                    icon: const Icon(Icons.close_rounded),
                    tooltip: 'Clear selection',
                    onPressed: _clearSelection,
                  )
                : null,
            actions: _selecting
                ? [
                    IconButton(
                      icon: Icon(
                        allFilteredSelected
                            ? Icons.deselect_rounded
                            : Icons.select_all_rounded,
                      ),
                      tooltip: allFilteredSelected ? 'Deselect all' : 'Select all',
                      onPressed: () => _selectAll(filtered),
                    ),
                    IconButton(
                      icon: Icon(Icons.delete_outline_rounded,
                          color: scheme.error),
                      tooltip: 'Delete selected',
                      onPressed: _deleteSelected,
                    ),
                  ]
                : null,
          ),
          body: Column(
            children: [
              // Search bar
              Padding(
                padding: EdgeInsets.fromLTRB(
                  BrandSpacing.md,
                  BrandSpacing.xs,
                  BrandSpacing.md,
                  BrandSpacing.sm,
                ),
                child: SearchBar(
                  controller: _searchController,
                  hintText: 'Search credentials…',
                  leading: Icon(Icons.search_rounded,
                      color: scheme.onSurfaceVariant),
                  trailing: _query.isNotEmpty
                      ? [
                          IconButton(
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () {
                              _searchController.clear();
                              FocusScope.of(context).unfocus();
                            },
                          )
                        ]
                      : null,
                  elevation: const WidgetStatePropertyAll(0),
                  backgroundColor: WidgetStatePropertyAll(
                      scheme.surfaceContainerHighest),
                  shape: WidgetStatePropertyAll(
                    RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: scheme.outlineVariant.withValues(alpha: 0.45),
                      ),
                    ),
                  ),
                ),
              ),

              // List
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Text(
                          _query.isEmpty
                              ? 'No credentials yet.'
                              : 'No results for "$_query".',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: EdgeInsets.only(
                          bottom: MediaQuery.viewPaddingOf(context).bottom +
                              BrandSpacing.lg,
                        ),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => Divider(
                          height: 1,
                          indent: 72,
                          endIndent: BrandSpacing.md,
                          color: scheme.outlineVariant
                              .withValues(alpha: 0.35),
                        ),
                        itemBuilder: (context, i) {
                          final c = filtered[i];
                          final isSelected = _selected.contains(c.id);
                          return _AllCredentialTile(
                            credential: c,
                            isSelected: isSelected,
                            isSelecting: _selecting,
                            onTap: () {
                              if (_selecting) {
                                _toggleSelect(c.id);
                              } else {
                                HapticFeedback.selectionClick();
                                showCredentialDetail(context, c);
                              }
                            },
                            onLongPress: () => _toggleSelect(c.id),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AllCredentialTile extends StatelessWidget {
  const _AllCredentialTile({
    required this.credential,
    required this.isSelected,
    required this.isSelecting,
    required this.onTap,
    required this.onLongPress,
  });

  final VaultCredential credential;
  final bool isSelected;
  final bool isSelecting;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final icon = _iconForName(credential.iconName);

    return Dismissible(
      key: ValueKey(credential.id),
      direction:
          isSelecting ? DismissDirection.none : DismissDirection.endToStart,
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
      onDismissed: (_) async {
        final id = credential.id;
        final name = credential.name;
        await CredentialProvider.instance.delete(id);
        if (context.mounted) {
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              content: Text('"$name" deleted'),
              action: SnackBarAction(
                label: 'Undo',
                onPressed: () async {
                  await CredentialProvider.instance.add(credential);
                },
              ),
            ),
          );
        }
      },
      child: Material(
        color: isSelected
            ? scheme.primaryContainer.withValues(alpha: 0.35)
            : Colors.transparent,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: BrandSpacing.md,
              vertical: BrandSpacing.sm,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Checkbox or icon
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: isSelecting
                      ? Checkbox(
                          key: const ValueKey('cb'),
                          value: isSelected,
                          onChanged: (_) => onTap(),
                          visualDensity: VisualDensity.compact,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(4),
                          ),
                        )
                      : DecoratedBox(
                          key: const ValueKey('icon'),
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
                            child: Icon(icon,
                                size: 22,
                                color: scheme.onPrimaryContainer),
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
                if (!isSelecting)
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
