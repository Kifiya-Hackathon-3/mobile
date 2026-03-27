import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../theme/brand_spacing.dart';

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

class _ShareItem {
  const _ShareItem({required this.id, required this.label});

  final String id;
  final String label;
}

class _ServiceShareSheet extends StatefulWidget {
  const _ServiceShareSheet();

  @override
  State<_ServiceShareSheet> createState() => _ServiceShareSheetState();
}

class _ServiceShareSheetState extends State<_ServiceShareSheet> {
  static const _pageCount = 2;

  static const _items = <_ShareItem>[
    _ShareItem(id: 'name', label: 'Legal name'),
    _ShareItem(id: 'photo', label: 'Profile photo'),
    _ShareItem(id: 'gov_id', label: 'Government e-ID'),
    _ShareItem(id: 'employment', label: 'Employment proof'),
    _ShareItem(id: 'phone', label: 'Phone number'),
  ];

  final PageController _pageController = PageController();
  final TextEditingController _serviceSearchController =
      TextEditingController();

  final Set<String> _selectedItems = {};
  int _pageIndex = 0;

  @override
  void dispose() {
    _pageController.dispose();
    _serviceSearchController.dispose();
    super.dispose();
  }

  bool get _canContinueToWhat =>
      _serviceSearchController.text.trim().isNotEmpty;

  bool get _canSend => _selectedItems.isNotEmpty;

  void _goToWhatPage() {
    if (!_canContinueToWhat) return;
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

  void _submit() {
    if (!_canSend) return;
    HapticFeedback.lightImpact();
    final messenger = ScaffoldMessenger.maybeOf(context);
    final who = _serviceSearchController.text.trim();
    Navigator.of(context).pop();
    messenger?.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(
          'Sharing ${_selectedItems.length} item(s) with $who — coming soon.',
        ),
      ),
    );
  }

  Widget _buildServicePage(ThemeData theme, ColorScheme scheme) {
    return ListView(
      padding: EdgeInsets.fromLTRB(
        BrandSpacing.lg,
        BrandSpacing.sm,
        BrandSpacing.lg,
        BrandSpacing.md,
      ),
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
          'Search by the organization or service name. '
          'There is no directory—enter exactly who should receive this package.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
            height: 1.45,
          ),
        ),
        SizedBox(height: BrandSpacing.lg),
        TextField(
          controller: _serviceSearchController,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) {
            if (_canContinueToWhat) _goToWhatPage();
          },
          decoration: InputDecoration(
            prefixIcon: Icon(
              Icons.search_rounded,
              color: scheme.onSurfaceVariant,
            ),
            hintText: 'Search organization or service name',
            filled: true,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(4 * BrandSpacing.u),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(4 * BrandSpacing.u),
              borderSide: BorderSide(
                color: scheme.outlineVariant.withValues(alpha: 0.65),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(4 * BrandSpacing.u),
              borderSide: BorderSide(
                color: scheme.primary.withValues(alpha: 0.85),
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWhatPage(ThemeData theme, ColorScheme scheme) {
    return ListView(
      padding: EdgeInsets.fromLTRB(
        BrandSpacing.lg,
        BrandSpacing.sm,
        BrandSpacing.lg,
        BrandSpacing.md,
      ),
      children: [
        Text(
          'What to share?',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
          ),
        ),
        SizedBox(height: BrandSpacing.sm),
        Text(
          'Recipient: ${_serviceSearchController.text.trim()}',
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.primary,
            fontWeight: FontWeight.w600,
            height: 1.35,
          ),
        ),
        SizedBox(height: BrandSpacing.md),
        Text(
          'Choose the pieces this service is allowed to receive. '
          'You stay in control of each disclosure.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
            height: 1.4,
          ),
        ),
        SizedBox(height: BrandSpacing.md),
        Wrap(
          spacing: BrandSpacing.sm,
          runSpacing: BrandSpacing.sm,
          children: _items.map((item) {
            final selected = _selectedItems.contains(item.id);
            return FilterChip(
              label: Text(item.label),
              selected: selected,
              showCheckmark: true,
              selectedColor: scheme.secondaryContainer.withValues(
                alpha: scheme.brightness == Brightness.dark ? 0.45 : 0.65,
              ),
              checkmarkColor: scheme.onSecondaryContainer,
              labelStyle: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w600,
                color: selected
                    ? scheme.onSecondaryContainer
                    : scheme.onSurface,
              ),
              side: BorderSide(
                color: scheme.outlineVariant.withValues(alpha: 0.5),
              ),
              onSelected: (v) {
                setState(() {
                  if (v) {
                    _selectedItems.add(item.id);
                  } else {
                    _selectedItems.remove(item.id);
                  }
                });
              },
            );
          }).toList(),
        ),
      ],
    );
  }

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
                'For banks, telcos, employers, and other services—not for '
                'verification requests. Use Request verification in the vault when a party must confirm a claim.',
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
                  backgroundColor: scheme.outlineVariant.withValues(
                    alpha: 0.35,
                  ),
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
              _buildWhatPage(theme, scheme),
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
                        onPressed: _canContinueToWhat ? _goToWhatPage : null,
                        style: FilledButton.styleFrom(
                          backgroundColor: scheme.secondary,
                          foregroundColor: scheme.onSecondary,
                          disabledBackgroundColor:
                              scheme.surfaceContainerHighest,
                          disabledForegroundColor: scheme.onSurfaceVariant,
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              4 * BrandSpacing.u,
                            ),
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
                      onPressed: _goToServicePage,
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
                              4 * BrandSpacing.u,
                            ),
                          ),
                        ),
                        child: const Text('Send to service'),
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}
