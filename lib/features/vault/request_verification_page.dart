import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/models/issuer.dart';
import '../../core/models/vault_credential.dart';
import '../../core/services/credential_provider.dart';
import '../../core/services/credential_request_provider.dart';
import '../../theme/brand_spacing.dart';
import 'repository/credential_request_repository.dart';
import 'repository/issuer_repository.dart';

class RequestVerificationPage extends StatefulWidget {
  const RequestVerificationPage({super.key});
  @override
  State<RequestVerificationPage> createState() => _RequestVerificationPageState();
}

class _RequestVerificationPageState extends State<RequestVerificationPage> {
  List<Issuer>? _issuers;
  String? _error;
  bool _loading = true;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool forceRefresh = false}) async {
    setState(() { _loading = true; _error = null; });
    try {
      final issuers = await IssuerRepository.instance.getIssuers(forceRefresh: forceRefresh);
      if (mounted) setState(() { _issuers = issuers; _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); _loading = false; });
    }
  }

  List<Issuer> get _filtered {
    if (_search.isEmpty) return _issuers ?? [];
    final q = _search.toLowerCase();
    return (_issuers ?? []).where((i) =>
      i.name.toLowerCase().contains(q) || i.id.toLowerCase().contains(q)
    ).toList();
  }

  void _onTapIssuer(Issuer issuer) {
    if (issuer.suspended) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('This issuer is suspended and cannot accept requests'),
      ));
      return;
    }
    if (!issuer.active) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('This issuer is not yet active'),
      ));
      return;
    }
    _showCredentialPicker(issuer);
  }

  void _showCredentialPicker(Issuer issuer) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CredentialPickerSheet(
        issuer: issuer,
        onCredentialsPicked: (selected) {
          Navigator.of(context).pop();
          _showSubmitSheet(issuer, selected);
        },
      ),
    );
  }

  void _showSubmitSheet(Issuer issuer, List<VaultCredential> selected) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SubmitRequestSheet(
        issuer: issuer,
        selectedCredentials: selected,
        onSubmitted: () {
          Navigator.of(context).pop();
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text('Verification request sent to ${issuer.name}'),
            backgroundColor: Colors.green.shade700,
          ));
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Request Verification')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(BrandSpacing.md, BrandSpacing.md, BrandSpacing.md, BrandSpacing.xs),
            child: SearchBar(
              hintText: 'Search issuers…',
              leading: Icon(Icons.search_rounded, color: scheme.onSurfaceVariant),
              elevation: const WidgetStatePropertyAll(0),
              backgroundColor: WidgetStatePropertyAll(scheme.surfaceContainerHighest),
              shape: WidgetStatePropertyAll(RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.45)),
              )),
              onChanged: (v) => setState(() => _search = v),
            ),
          ),
          Expanded(
            child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                ? Center(child: Padding(
                    padding: const EdgeInsets.all(BrandSpacing.lg),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.wifi_off_rounded, size: 48, color: scheme.onSurfaceVariant),
                      const SizedBox(height: BrandSpacing.sm),
                      Text('Failed to load issuers', style: theme.textTheme.titleMedium),
                      const SizedBox(height: BrandSpacing.xs),
                      Text(_error!, textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                      const SizedBox(height: BrandSpacing.md),
                      FilledButton.tonal(onPressed: () => _load(forceRefresh: true), child: const Text('Retry')),
                    ]),
                  ))
                : RefreshIndicator(
                    onRefresh: () => _load(forceRefresh: true),
                    child: _filtered.isEmpty
                      ? ListView(children: [Padding(
                          padding: const EdgeInsets.all(BrandSpacing.lg),
                          child: Center(child: Text(
                            _search.isEmpty ? 'No issuers available' : 'No results for "$_search"',
                            style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                          )),
                        )])
                      : ListView.separated(
                          itemCount: _filtered.length,
                          separatorBuilder: (_, __) => Divider(height: 1,
                            indent: BrandSpacing.md, endIndent: BrandSpacing.md,
                            color: scheme.outlineVariant.withValues(alpha: 0.3)),
                          itemBuilder: (context, i) {
                            final issuer = _filtered[i];
                            return ListTile(
                              title: Text(issuer.name),
                              subtitle: Text(
                                (issuer.organization?.isNotEmpty == true) ? issuer.organization! : issuer.id,
                                style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                              ),
                              trailing: Chip(
                                label: Text(
                                  issuer.suspended ? 'Suspended' : issuer.active ? 'Active' : 'Pending',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: issuer.suspended
                                        ? Colors.orange.shade800
                                        : issuer.active
                                            ? Colors.green.shade800
                                            : scheme.onSurfaceVariant,
                                  ),
                                ),
                                backgroundColor: issuer.suspended
                                    ? Colors.orange.withValues(alpha: 0.12)
                                    : issuer.active
                                        ? Colors.green.withValues(alpha: 0.12)
                                        : scheme.surfaceContainerHighest,
                                side: BorderSide.none,
                                padding: const EdgeInsets.symmetric(horizontal: 4),
                              ),
                              onTap: () => _onTapIssuer(issuer),
                            );
                          },
                        ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _CredentialPickerSheet extends StatefulWidget {
  const _CredentialPickerSheet({required this.issuer, required this.onCredentialsPicked});
  final Issuer issuer;
  final void Function(List<VaultCredential>) onCredentialsPicked;

  @override
  State<_CredentialPickerSheet> createState() => _CredentialPickerSheetState();
}

class _CredentialPickerSheetState extends State<_CredentialPickerSheet> {
  final Set<String> _selected = {};

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final credentials = CredentialProvider.instance.credentials;

    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom + MediaQuery.viewPaddingOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(child: Padding(
            padding: const EdgeInsets.only(top: BrandSpacing.sm),
            child: Container(width: 36, height: 4,
              decoration: BoxDecoration(color: scheme.outlineVariant, borderRadius: BorderRadius.circular(2))),
          )),
          Padding(
            padding: const EdgeInsets.fromLTRB(BrandSpacing.md, BrandSpacing.md, BrandSpacing.md, BrandSpacing.xs),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Select credentials', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text('Choose what to share with ${widget.issuer.name}',
                style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
            ]),
          ),
          Divider(height: 1, indent: BrandSpacing.md, endIndent: BrandSpacing.md,
            color: scheme.outlineVariant.withValues(alpha: 0.4)),
          if (credentials.isEmpty)
            Padding(
              padding: const EdgeInsets.all(BrandSpacing.lg),
              child: Center(child: Text('Your vault is empty. Add credentials first.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant))),
            )
          else
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.45),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: credentials.length,
                itemBuilder: (context, i) {
                  final c = credentials[i];
                  final checked = _selected.contains(c.id);
                  return CheckboxListTile(
                    value: checked,
                    onChanged: (_) {
                      HapticFeedback.selectionClick();
                      setState(() {
                        if (checked) _selected.remove(c.id); else _selected.add(c.id);
                      });
                    },
                    title: Text(c.name, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                    subtitle: Text(c.description, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                    secondary: DecoratedBox(
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(BrandSpacing.xs + 2),
                        child: Icon(_artifactIcon(c.artifactType), size: 18, color: scheme.onPrimaryContainer),
                      ),
                    ),
                    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
                    controlAffinity: ListTileControlAffinity.trailing,
                  );
                },
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(BrandSpacing.md, BrandSpacing.sm, BrandSpacing.md, BrandSpacing.md),
            child: FilledButton(
              onPressed: _selected.isEmpty ? null : () {
                final selected = CredentialProvider.instance.credentials
                    .where((c) => _selected.contains(c.id)).toList();
                widget.onCredentialsPicked(selected);
              },
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              child: Text('Continue with ${_selected.length} credential${_selected.length == 1 ? '' : 's'}'),
            ),
          ),
        ],
      ),
    );
  }

  IconData _artifactIcon(String? type) {
    switch (type) {
      case 'image': return Icons.image_outlined;
      case 'token': return Icons.key_rounded;
      default: return Icons.sticky_note_2_outlined;
    }
  }
}

class _SubmitRequestSheet extends StatefulWidget {
  const _SubmitRequestSheet({
    required this.issuer,
    required this.selectedCredentials,
    required this.onSubmitted,
  });
  final Issuer issuer;
  final List<VaultCredential> selectedCredentials;
  final VoidCallback onSubmitted;

  @override
  State<_SubmitRequestSheet> createState() => _SubmitRequestSheetState();
}

class _SubmitRequestSheetState extends State<_SubmitRequestSheet> {
  final _typeController = TextEditingController(text: 'identity_verification');
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _typeController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final type = _typeController.text.trim();
    if (type.isEmpty) {
      setState(() => _error = 'Request type is required.');
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      final request = await CredentialRequestRepository.instance.createAndSubmit(
        targetIssuerId: widget.issuer.id,
        targetIssuerName: widget.issuer.name,
        credentials: widget.selectedCredentials,
        type: type,
      );
      await CredentialRequestProvider.instance.add(request);
      if (mounted) widget.onSubmitted();
    } catch (e) {
      if (mounted) setState(() {
        _loading = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom + MediaQuery.viewPaddingOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(BrandSpacing.md, BrandSpacing.sm, BrandSpacing.md, BrandSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: Container(width: 36, height: 4, margin: const EdgeInsets.only(bottom: BrandSpacing.md),
              decoration: BoxDecoration(color: scheme.outlineVariant, borderRadius: BorderRadius.circular(2)))),

            Row(children: [
              DecoratedBox(
                decoration: BoxDecoration(color: scheme.secondaryContainer.withValues(alpha: 0.55), borderRadius: BorderRadius.circular(12)),
                child: Padding(padding: const EdgeInsets.all(BrandSpacing.sm),
                  child: Icon(Icons.verified_user_outlined, size: 22, color: scheme.onSecondaryContainer)),
              ),
              const SizedBox(width: BrandSpacing.sm),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('ISSUER', style: theme.textTheme.labelSmall?.copyWith(
                  letterSpacing: 0.8, fontWeight: FontWeight.w600, color: scheme.onSurfaceVariant)),
                Text(widget.issuer.name, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
              ])),
            ]),
            const SizedBox(height: BrandSpacing.md),

            Text('SHARING', style: theme.textTheme.labelSmall?.copyWith(
              letterSpacing: 0.8, fontWeight: FontWeight.w600, color: scheme.onSurfaceVariant)),
            const SizedBox(height: BrandSpacing.xs),
            Wrap(
              spacing: BrandSpacing.xs,
              runSpacing: BrandSpacing.xs,
              children: widget.selectedCredentials.map((c) => Chip(
                label: Text(c.name),
                avatar: Icon(_artifactIcon(c.artifactType), size: 14),
                backgroundColor: scheme.primaryContainer.withValues(alpha: 0.4),
                side: BorderSide.none,
                labelStyle: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w600),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                visualDensity: VisualDensity.compact,
              )).toList(),
            ),
            const SizedBox(height: BrandSpacing.md),

            TextField(
              controller: _typeController,
              decoration: const InputDecoration(
                labelText: 'Request type',
                hintText: 'e.g. identity_verification',
              ),
            ),
            const SizedBox(height: BrandSpacing.sm),

            if (_error != null)
              Container(
                margin: const EdgeInsets.only(bottom: BrandSpacing.sm),
                padding: const EdgeInsets.symmetric(horizontal: BrandSpacing.md, vertical: BrandSpacing.sm),
                decoration: BoxDecoration(
                  color: scheme.errorContainer.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(children: [
                  Icon(Icons.error_outline_rounded, size: 16, color: scheme.error),
                  const SizedBox(width: BrandSpacing.xs),
                  Expanded(child: Text(_error!, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onErrorContainer))),
                ]),
              ),

            FilledButton(
              onPressed: _loading ? null : _submit,
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              child: _loading
                ? SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: scheme.onPrimary))
                : const Text('Submit verification request'),
            ),
          ],
        ),
      ),
    );
  }

  IconData _artifactIcon(String? type) {
    switch (type) {
      case 'image': return Icons.image_outlined;
      case 'token': return Icons.key_rounded;
      default: return Icons.sticky_note_2_outlined;
    }
  }
}
