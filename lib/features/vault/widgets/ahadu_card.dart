import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../app/branding_assets.dart';
import '../../../core/services/user_storage_service.dart';
import '../../../theme/brand_colors.dart';
import '../../../theme/brand_spacing.dart';

/// Hero vault card — Ahadu brand, modern fintech-style surface.
class AhaduCard extends StatefulWidget {
  const AhaduCard({super.key});

  @override
  State<AhaduCard> createState() => _AhaduCardState();
}

class _AhaduCardState extends State<AhaduCard> {
  static const String _uuidMasked = '••••••••-••••-••••-••••-•••••••••••••';

  bool _showId = false;
  String? _ahaduId;

  @override
  void initState() {
    super.initState();
    _loadId();
  }

  Future<void> _loadId() async {
    final id = await UserStorageService.instance.loadRegisteredUserId();
    if (mounted) setState(() => _ahaduId = id);
  }

  void _copyAhaduId(BuildContext context) {
    final id = _ahaduId;
    if (id == null) return;
    HapticFeedback.lightImpact();
    Clipboard.setData(ClipboardData(text: id));
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      const SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('Ahadu ID copied to clipboard'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: BrandColors.primary.withValues(alpha: 0.32),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: AspectRatio(
          aspectRatio: 1.42,
          child: Stack(
            fit: StackFit.expand,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      BrandColors.primary,
                      BrandColors.primary.withValues(alpha: 0.82),
                      BrandColors.dark,
                    ],
                    stops: const [0.0, 0.45, 1.0],
                  ),
                ),
              ),
              Positioned(
                right: -48,
                top: -48,
                child: CircleAvatar(
                  radius: 72,
                  backgroundColor: Colors.white.withValues(alpha: 0.07),
                ),
              ),
              Positioned(
                left: -36,
                bottom: -24,
                child: CircleAvatar(
                  radius: 56,
                  backgroundColor: BrandColors.secondary.withValues(alpha: 0.14),
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.14),
                      width: 1,
                    ),
                    borderRadius: BorderRadius.circular(22),
                  ),
                ),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 72,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white.withValues(alpha: 0.12),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: Padding(
                  padding: EdgeInsets.all(BrandSpacing.md),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.topLeft,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: constraints.maxWidth,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Align(
                                alignment: Alignment.centerLeft,
                                child: SvgPicture.asset(
                                  BrandingAssets.fullLogoSvg,
                                  height: 36,
                                  width: 36 * (205 / 250),
                                  fit: BoxFit.contain,
                                  colorFilter: ColorFilter.mode(
                                    Colors.white.withValues(alpha: 0.92),
                                    BlendMode.srcIn,
                                  ),
                                ),
                              ),
                              SizedBox(height: BrandSpacing.sm),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Digital Identification Card',
                                      style: textTheme.bodySmall?.copyWith(
                                        color: Colors.white.withValues(
                                          alpha: 0.62,
                                        ),
                                        fontWeight: FontWeight.w500,
                                        letterSpacing: 0.2,
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: BrandSpacing.xs),
                                  Transform.scale(
                                    scale: 0.72,
                                    child: Switch(
                                      value: _showId,
                                      onChanged: (v) {
                                        HapticFeedback.selectionClick();
                                        setState(() => _showId = v);
                                      },
                                      activeThumbColor: BrandColors.light,
                                      activeTrackColor:
                                          BrandColors.secondary.withValues(
                                        alpha: 0.85,
                                      ),
                                      inactiveThumbColor: Colors.white
                                          .withValues(alpha: 0.9),
                                      inactiveTrackColor: Colors.white
                                          .withValues(alpha: 0.22),
                                      trackOutlineColor:
                                          WidgetStateProperty.resolveWith(
                                        (states) => Colors.white.withValues(
                                          alpha: states.contains(
                                                WidgetState.selected,
                                              )
                                              ? 0
                                              : 0.35,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: BrandSpacing.xs),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: AnimatedSwitcher(
                                      duration: const Duration(
                                        milliseconds: 200,
                                      ),
                                      switchInCurve: Curves.easeOut,
                                      switchOutCurve: Curves.easeIn,
                                      child: Text(
                                        _showId
                                            ? (_ahaduId ?? '—')
                                            : (_ahaduId != null
                                                ? _uuidMasked
                                                : 'Not yet registered'),
                                        key: ValueKey(_showId),
                                        maxLines: 3,
                                        softWrap: true,
                                        style: textTheme.titleSmall?.copyWith(
                                          color: Colors.white.withValues(
                                            alpha: 0.95,
                                          ),
                                          fontWeight: FontWeight.w600,
                                          letterSpacing: 0.35,
                                          height: 1.35,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: _ahaduId != null
                                        ? () => _copyAhaduId(context)
                                        : null,
                                    tooltip: 'Copy Ahadu ID',
                                    visualDensity: VisualDensity.compact,
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(
                                      minWidth: 40,
                                      minHeight: 40,
                                    ),
                                    icon: Icon(
                                      Icons.copy_rounded,
                                      size: 22,
                                      color: Colors.white.withValues(
                                        alpha: 0.88,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
