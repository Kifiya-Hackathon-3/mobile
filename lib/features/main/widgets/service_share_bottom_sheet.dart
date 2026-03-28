import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/models/vault_credential.dart';
import '../../../core/network/wallet_api_client.dart';
import '../../../core/services/credential_provider.dart';
import '../../../core/services/credential_request_provider.dart';
import '../../../core/services/user_storage_service.dart';
import '../../../theme/brand_spacing.dart';
import '../../auth/repository/registration_repository.dart';

/// Share identity attributes with a **service** (bank, telco, employer portal)—
/// not the same flow as **Request verification** in the vault.
Future<void> showServiceShareBottomSheet(BuildContext context) async {
  HapticFeedback.lightImpact();
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(6 * BrandSpacing.u),
      ),
    ),
    builder: (ctx) {
      final viewInsets = MediaQuery.viewInsetsOf(ctx);
      final height = MediaQuery.sizeOf(ctx).height * 0.88;
      return Padding(
        padding: EdgeInsets.only(bottom: viewInsets.bottom),
        child: SizedBox(
          height: height,
          child: const _ServiceShareSheet(),
        ),
      );
    },
  );
}

// ── Models ────────────────────────────────────────────────────────────────────

class _ServiceProvider {
  const _ServiceProvider({
    required this.id,
    required this.name,
    required this.contactEmail,
    required this.website,
  });

  final String id;
  final String name;
  final String contactEmail;
  final String website;

  factory _ServiceProvider.fromJson(Map<String, dynamic> json) {
    return _ServiceProvider(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      contactEmail: json['contact_email'] as String? ?? '',
      website: json['website'] as String? ?? '',
    );
  }
}

// ── Sheet ─────────────────────────────────────────────────────────────────────

class _ServiceShareSheet extends StatefulWidget {
  const _ServiceShareSheet();

  @override
  State<_ServiceShareSheet> createState() => _ServiceShareSheetState();
}

class _ServiceShareSheetState extends State<_ServiceShareSheet> {
  static const _pageCount = 2;

  final PageController _pageController = PageController();
  final TextEditingController _searchController = TextEditingController();
  final Set<String> _selectedCredentialIds = {};

  int _pageIndex = 0;
  _ServiceProvider? _selectedProvider;

  // Step 1 — service providers
  List<_ServiceProvider> _allProviders = [];
  bool _loadingProviders = true;
  String? _providersError;

  // Step 2 — sending
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _fetchProviders();
    _searchController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _pageController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  // ── Approved credentials ──────────────────────────────────────────────────

  /// Returns vault credentials that appear in at least one approved request.
  List<VaultCredential> get _approvedCredentials {
    final approvedNames = <String>{};
    for (final req in CredentialRequestProvider.instance.requests) {
      if (req.status.toLowerCase() == 'approved') {
        approvedNames.addAll(req.credentialNames);
      }
    }
    return CredentialProvider.instance.credentials
        .where((c) => approvedNames.contains(c.name))
        .toList();
  }

  // ── API helpers ───────────────────────────────────────────────────────────

  Future<void> _fetchProviders() async {
    setState(() {
      _loadingProviders = true;
      _providersError = null;
    });
    try {
      final response = await WalletApiClient.instance.dio
          .get<dynamic>('/v1/service-providers');
      final data = response.data as List<dynamic>;
      if (mounted) {
        setState(() {
          _allProviders = data
              .map((e) =>
                  _ServiceProvider.fromJson(e as Map<String, dynamic>))
              .toList();
          _loadingProviders = false;
        });
      }
    } on DioException catch (e) {
      if (mounted) {
        setState(() {
          _providersError =
              RegistrationRepository.friendlyError(e);
          _loadingProviders = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _providersError = 'Failed to load service providers';
          _loadingProviders = false;
        });
      }
    }
  }

  Map<String, dynamic> _buildClaims(List<VaultCredential> credentials) {
    final claims = <String, dynamic>{};
    for (final c in credentials) {
      final key = c.name
          .toLowerCase()
          .replaceAll(RegExp(r'\s+'), '_')
          .replaceAll(RegExp(r'[^a-z0-9_]'), '');
      final entry = <String, dynamic>{
        'name': c.name,
        'description': c.description,
        if (c.note?.isNotEmpty == true) 'note': c.note,
      };
      if (c.artifactType == 'image' && c.artifactData != null) {
        entry['image'] = 'data:image/jpeg;base64,${c.artifactData}';
      } else if (c.artifactType == 'token' && c.artifactData != null) {
        entry['token'] = c.artifactData;
      }
      claims[key] = entry;
    }
    return claims;
  }

  Future<void> _submit() async {
    if (_selectedCredentialIds.isEmpty || _selectedProvider == null) return;
    setState(() => _sending = true);

    final approved = _approvedCredentials;
    final selected =
        approved.where((c) => _selectedCredentialIds.contains(c.id)).toList();

    final individualId =
        await UserStorageService.instance.loadWalletId() ?? '';

    // credential_type = sanitized name of first selected credential
    final credentialType = selected.first.name
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), '_')
        .replaceAll(RegExp(r'[^a-z0-9_]'), '');

    final claims = _buildClaims(selected);

    try {
      await WalletApiClient.instance.dio
          .post<dynamic>('/v1/service-providers/credential-requests', data: {
        'individual_id': individualId,
        'credential_type': credentialType,
        'claims': claims,
        'service_provider_id': _selectedProvider!.id,
      });

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(
              'Shared ${selected.length} credential(s) with ${_selectedProvider!.name}.',
            ),
          ),
        );
      }
    } on DioException catch (e) {
      if (mounted) {
        setState(() => _sending = false);
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: Theme.of(context).colorScheme.errorContainer,
            content: Text(
              RegistrationRepository.friendlyError(e),
              style: TextStyle(
                color: Theme.of(context).colorScheme.onErrorContainer,
              ),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _sending = false);
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text('Failed to share credentials. Please try again.'),
          ),
        );
      }
    }
  }

  // ── Computed ──────────────────────────────────────────────────────────────

  List<_ServiceProvider> get _filtered {
    final q = _searchController.text.trim().toLowerCase();
    if (q.isEmpty) return _allProviders;
    return _allProviders
        .where((p) =>
            p.name.toLowerCase().contains(q) ||
            p.contactEmail.toLowerCase().contains(q) ||
            p.website.toLowerCase().contains(q))
        .toList();
  }

  bool get _canContinue => _selectedProvider != null;
  bool get _canSend =>
      _selectedCredentialIds.isNotEmpty && !_sending;

  void _goToWhatPage() {
    if (!_canContinue) return;
    HapticFeedback.lightImpact();
    FocusScope.of(context).unfocus();
    _pageController.animateToPage(
      1,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  void _goToServicePage() {
    HapticFeedback.selectionClick();
    FocusScope.of(context).unfocus();
    _pageController.animateToPage(
      0,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  // ── Pages ─────────────────────────────────────────────────────────────────

  Widget _buildServicePage(ThemeData theme, ColorScheme scheme) {
    final filtered = _filtered;

    return RefreshIndicator(
      onRefresh: _fetchProviders,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                BrandSpacing.lg,
                BrandSpacing.sm,
                BrandSpacing.lg,
                BrandSpacing.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Who are you sharing with?',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                    ),
                  ),
                  SizedBox(height: BrandSpacing.sm),
                  Text(
                    'Select the service provider you want to share your credentials with.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.45,
                    ),
                  ),
                  SizedBox(height: BrandSpacing.md),
                  TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        color: scheme.onSurfaceVariant,
                      ),
                      hintText: 'Search by name, email or website',
                      filled: true,
                      border: OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(4 * BrandSpacing.u),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(4 * BrandSpacing.u),
                        borderSide: BorderSide(
                          color:
                              scheme.outlineVariant.withValues(alpha: 0.65),
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(4 * BrandSpacing.u),
                        borderSide: BorderSide(
                          color: scheme.primary.withValues(alpha: 0.85),
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_loadingProviders)
            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_providersError != null)
            SliverFillRemaining(
              child: Center(
                child: Padding(
                  padding: EdgeInsets.all(BrandSpacing.lg),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.cloud_off_rounded,
                          size: 48,
                          color: scheme.onSurfaceVariant
                              .withValues(alpha: 0.5)),
                      SizedBox(height: BrandSpacing.md),
                      Text(
                        _providersError!,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      SizedBox(height: BrandSpacing.md),
                      FilledButton.icon(
                        onPressed: _fetchProviders,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else if (filtered.isEmpty)
            SliverFillRemaining(
              child: Center(
                child: Text(
                  _searchController.text.trim().isEmpty
                      ? 'No service providers available'
                      : 'No results for "${_searchController.text.trim()}"',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                BrandSpacing.lg,
                0,
                BrandSpacing.lg,
                BrandSpacing.md,
              ),
              sliver: SliverList.separated(
                itemCount: filtered.length,
                separatorBuilder: (_, __) =>
                    SizedBox(height: BrandSpacing.xs),
                itemBuilder: (_, i) {
                  final p = filtered[i];
                  final selected = _selectedProvider?.id == p.id;
                  return _ProviderTile(
                    provider: p,
                    selected: selected,
                    onTap: () =>
                        setState(() => _selectedProvider = p),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCredentialPage(ThemeData theme, ColorScheme scheme) {
    final approved = _approvedCredentials;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        BrandSpacing.lg,
        BrandSpacing.sm,
        BrandSpacing.lg,
        BrandSpacing.md,
      ),
      children: [
        Text(
          'Which credentials to share?',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
          ),
        ),
        SizedBox(height: BrandSpacing.xs),
        if (_selectedProvider != null)
          Text(
            'Recipient: ${_selectedProvider!.name}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.primary,
              fontWeight: FontWeight.w600,
              height: 1.35,
            ),
          ),
        SizedBox(height: BrandSpacing.sm),
        Text(
          'Only your approved credentials are shown. Select one or more to share.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
            height: 1.4,
          ),
        ),
        SizedBox(height: BrandSpacing.md),
        if (approved.isEmpty)
          Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: BrandSpacing.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.verified_outlined,
                    size: 48,
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.4),
                  ),
                  SizedBox(height: BrandSpacing.md),
                  Text(
                    'No approved credentials yet.\nRequest verification from an issuer first.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          ...approved.map((c) {
            final selected = _selectedCredentialIds.contains(c.id);
            return Padding(
              padding: EdgeInsets.only(bottom: BrandSpacing.xs),
              child: _CredentialCheckTile(
                credential: c,
                selected: selected,
                onToggle: () => setState(() {
                  if (selected) {
                    _selectedCredentialIds.remove(c.id);
                  } else {
                    _selectedCredentialIds.add(c.id);
                  }
                }),
              ),
            );
          }),
      ],
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bottomSafe = MediaQuery.viewPaddingOf(context).bottom;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            BrandSpacing.lg,
            BrandSpacing.sm,
            BrandSpacing.lg,
            BrandSpacing.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Share with a service',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.35,
                ),
              ),
              SizedBox(height: BrandSpacing.xs),
              Text(
                'Share approved credentials with banks, telcos, employers and other services.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
              SizedBox(height: BrandSpacing.md),
              ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: LinearProgressIndicator(
                  value: (_pageIndex + 1) / _pageCount,
                  minHeight: 4,
                  backgroundColor:
                      scheme.outlineVariant.withValues(alpha: 0.35),
                  color: scheme.secondary,
                ),
              ),
              SizedBox(height: BrandSpacing.xs),
              Text(
                'Step ${_pageIndex + 1} of $_pageCount',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: PageView(
            controller: _pageController,
            physics: const NeverScrollableScrollPhysics(),
            onPageChanged: (i) => setState(() => _pageIndex = i),
            children: [
              _buildServicePage(theme, scheme),
              _buildCredentialPage(theme, scheme),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            BrandSpacing.lg,
            BrandSpacing.sm,
            BrandSpacing.lg,
            BrandSpacing.md + bottomSafe,
          ),
          child: _pageIndex == 0
              ? Row(
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                    SizedBox(width: BrandSpacing.sm),
                    Expanded(
                      child: FilledButton(
                        onPressed: _canContinue ? _goToWhatPage : null,
                        style: FilledButton.styleFrom(
                          backgroundColor: scheme.secondary,
                          foregroundColor: scheme.onSecondary,
                          disabledBackgroundColor:
                              scheme.surfaceContainerHighest,
                          disabledForegroundColor: scheme.onSurfaceVariant,
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                                4 * BrandSpacing.u),
                          ),
                        ),
                        child: const Text('Continue'),
                      ),
                    ),
                  ],
                )
              : Row(
                  children: [
                    TextButton(
                      onPressed: _sending ? null : _goToServicePage,
                      child: const Text('Back'),
                    ),
                    SizedBox(width: BrandSpacing.sm),
                    Expanded(
                      child: FilledButton(
                        onPressed: _canSend ? _submit : null,
                        style: FilledButton.styleFrom(
                          backgroundColor: scheme.secondary,
                          foregroundColor: scheme.onSecondary,
                          disabledBackgroundColor:
                              scheme.surfaceContainerHighest,
                          disabledForegroundColor: scheme.onSurfaceVariant,
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                                4 * BrandSpacing.u),
                          ),
                        ),
                        child: _sending
                            ? SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: scheme.onSecondary,
                                ),
                              )
                            : const Text('Share credentials'),
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

// ── Provider tile ─────────────────────────────────────────────────────────────

class _ProviderTile extends StatelessWidget {
  const _ProviderTile({
    required this.provider,
    required this.selected,
    required this.onTap,
  });

  final _ServiceProvider provider;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      decoration: BoxDecoration(
        color: selected
            ? scheme.secondaryContainer.withValues(
                alpha:
                    scheme.brightness == Brightness.dark ? 0.35 : 0.5)
            : scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: selected
              ? scheme.secondary
              : scheme.outlineVariant.withValues(alpha: 0.45),
          width: selected ? 2 : 1,
        ),
      ),
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: BrandSpacing.md,
            vertical: BrandSpacing.sm,
          ),
          child: Row(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: scheme.primaryContainer.withValues(
                    alpha:
                        scheme.brightness == Brightness.dark ? 0.35 : 0.5,
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Padding(
                  padding: EdgeInsets.all(BrandSpacing.sm),
                  child: Icon(Icons.business_rounded,
                      size: 20, color: scheme.onPrimaryContainer),
                ),
              ),
              SizedBox(width: BrandSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      provider.name,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.1,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (provider.contactEmail.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        provider.contactEmail,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    if (provider.website.isNotEmpty) ...[
                      const SizedBox(height: 1),
                      Text(
                        provider.website,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.primary.withValues(alpha: 0.8),
                          fontSize: 11,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              if (selected)
                Icon(Icons.check_circle_rounded,
                    color: scheme.secondary, size: 20)
              else
                Icon(Icons.radio_button_unchecked_rounded,
                    color:
                        scheme.onSurfaceVariant.withValues(alpha: 0.4),
                    size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Credential check tile ─────────────────────────────────────────────────────

class _CredentialCheckTile extends StatelessWidget {
  const _CredentialCheckTile({
    required this.credential,
    required this.selected,
    required this.onToggle,
  });

  final VaultCredential credential;
  final bool selected;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      decoration: BoxDecoration(
        color: selected
            ? scheme.secondaryContainer.withValues(
                alpha:
                    scheme.brightness == Brightness.dark ? 0.35 : 0.5)
            : scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: selected
              ? scheme.secondary
              : scheme.outlineVariant.withValues(alpha: 0.45),
          width: selected ? 2 : 1,
        ),
      ),
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onToggle();
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: BrandSpacing.md,
            vertical: BrandSpacing.sm,
          ),
          child: Row(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: scheme.primaryContainer.withValues(
                    alpha:
                        scheme.brightness == Brightness.dark ? 0.35 : 0.5,
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Padding(
                  padding: EdgeInsets.all(BrandSpacing.sm),
                  child: Icon(Icons.verified_rounded,
                      size: 20, color: scheme.onPrimaryContainer),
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
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      credential.description,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 150),
                child: selected
                    ? Icon(Icons.check_box_rounded,
                        key: const ValueKey(true),
                        color: scheme.secondary,
                        size: 22)
                    : Icon(Icons.check_box_outline_blank_rounded,
                        key: const ValueKey(false),
                        color: scheme.onSurfaceVariant.withValues(alpha: 0.4),
                        size: 22),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
