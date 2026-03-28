import 'package:flutter/material.dart';

import '../../core/models/credential_request.dart';
import '../../core/services/credential_request_provider.dart';
import '../../features/vault/repository/credential_request_repository.dart';
import '../../theme/brand_spacing.dart';

class ActivityPage extends StatefulWidget {
  const ActivityPage({super.key});

  @override
  State<ActivityPage> createState() => _ActivityPageState();
}

class _ActivityPageState extends State<ActivityPage> {
  bool _refreshing = false;

  Future<void> _refreshStatuses() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    final requests = CredentialRequestProvider.instance.requests;
    for (final req in requests) {
      // Skip already-terminal statuses
      final s = req.status.toLowerCase();
      if (s == 'approved' || s == 'rejected') continue;

      final data = await CredentialRequestRepository.instance.fetchStatus(req.id);
      if (data == null) continue;

      final newStatus = data['status'] as String? ?? req.status;
      if (newStatus != req.status) {
        DateTime? reviewedAt;
        final ra = data['reviewed_at'] as String?;
        if (ra != null) reviewedAt = DateTime.tryParse(ra);
        await CredentialRequestProvider.instance.updateStatus(
          req.id,
          newStatus,
          reviewedAt: reviewedAt,
        );
      }
    }
    if (mounted) setState(() => _refreshing = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bottomPad = BrandSpacing.sectionHi + MediaQuery.viewPaddingOf(context).bottom;

    return ListenableBuilder(
      listenable: CredentialRequestProvider.instance,
      builder: (context, _) {
        final requests = CredentialRequestProvider.instance.requests;

        if (requests.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(BrandSpacing.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.history_rounded, size: 56,
                      color: scheme.onSurfaceVariant.withValues(alpha: 0.4)),
                  const SizedBox(height: BrandSpacing.md),
                  Text(
                    'We will display your history here once you start sharing credentials.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: _refreshStatuses,
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
                BrandSpacing.md, BrandSpacing.lg, BrandSpacing.md, bottomPad),
            itemCount: requests.length,
            separatorBuilder: (_, __) => const SizedBox(height: BrandSpacing.md),
            itemBuilder: (context, i) {
              final req = requests[requests.length - 1 - i];
              return _ActivityListCard(request: req);
            },
          ),
        );
      },
    );
  }
}

// ── Card ──────────────────────────────────────────────────────────────────

class _ActivityListCard extends StatelessWidget {
  const _ActivityListCard({required this.request});

  final CredentialRequest request;

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'submitted': return Colors.blue.shade700;
      case 'pending':   return Colors.amber.shade800;
      case 'approved':  return Colors.green.shade700;
      case 'rejected':  return Colors.red.shade700;
      default:          return Colors.grey.shade600;
    }
  }

  Color _statusBg(String status) {
    switch (status.toLowerCase()) {
      case 'submitted': return Colors.blue.withValues(alpha: 0.12);
      case 'pending':   return Colors.amber.withValues(alpha: 0.12);
      case 'approved':  return Colors.green.withValues(alpha: 0.12);
      case 'rejected':  return Colors.red.withValues(alpha: 0.12);
      default:          return Colors.grey.withValues(alpha: 0.12);
    }
  }

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final date = DateTime(dt.year, dt.month, dt.day);
    final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final min = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour < 12 ? 'AM' : 'PM';
    final time = '$h:$min $ampm';
    if (date == today) return 'Today · $time';
    if (date == today.subtract(const Duration(days: 1))) return 'Yesterday · $time';
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[dt.month - 1]} ${dt.day} · $time';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final statusColor = _statusColor(request.status);
    final statusBg = _statusBg(request.status);
    final isApproved = request.status.toLowerCase() == 'approved';
    final isRejected = request.status.toLowerCase() == 'rejected';

    return Material(
      color: scheme.surfaceContainerHighest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isApproved
              ? Colors.green.withValues(alpha: 0.35)
              : isRejected
                  ? Colors.red.withValues(alpha: 0.35)
                  : scheme.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(BrandSpacing.md + BrandSpacing.xs),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer.withValues(
                      alpha: scheme.brightness == Brightness.dark ? 0.35 : 0.5,
                    ),
                    borderRadius: BorderRadius.circular(BrandSpacing.sm),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(BrandSpacing.sm),
                    child: Icon(Icons.verified_user_outlined, size: 22,
                        color: scheme.onPrimaryContainer),
                  ),
                ),
                const SizedBox(width: BrandSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Tag
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: scheme.secondaryContainer.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          'VERIFICATION',
                          style: theme.textTheme.labelSmall?.copyWith(
                            letterSpacing: 0.65,
                            fontWeight: FontWeight.w700,
                            color: scheme.secondary,
                            height: 1.1,
                          ),
                        ),
                      ),
                      const SizedBox(height: BrandSpacing.xs),
                      Text(
                        request.targetIssuerName,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.1,
                        ),
                      ),
                    ],
                  ),
                ),
                // Status chip
                Chip(
                  label: Text(
                    request.status,
                    style: TextStyle(
                        fontSize: 11,
                        color: statusColor,
                        fontWeight: FontWeight.w700),
                  ),
                  backgroundColor: statusBg,
                  side: BorderSide.none,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: BrandSpacing.sm),

            // Credential names
            Text(
              request.credentialNames.join(', '),
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
            const SizedBox(height: BrandSpacing.sm),

            // Timestamps row
            Row(
              children: [
                Icon(Icons.schedule_rounded, size: 13,
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.6)),
                const SizedBox(width: 4),
                Text(
                  _formatDate(request.createdAt),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.75),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (isApproved && request.approvedAt != null) ...[
                  const SizedBox(width: BrandSpacing.sm),
                  Icon(Icons.check_circle_rounded, size: 13,
                      color: Colors.green.shade600),
                  const SizedBox(width: 4),
                  Text(
                    'Approved ${_formatDate(request.approvedAt!)}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: Colors.green.shade700,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                if (isRejected && request.reviewedAt != null) ...[
                  const SizedBox(width: BrandSpacing.sm),
                  Icon(Icons.cancel_rounded, size: 13,
                      color: Colors.red.shade600),
                  const SizedBox(width: 4),
                  Text(
                    'Rejected ${_formatDate(request.reviewedAt!)}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: Colors.red.shade700,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
