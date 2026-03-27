import 'package:flutter/material.dart';

import '../theme/brand_spacing.dart';
import 'android_emulator_host.dart';

/// Desktop-only: runs `flutter emulators --launch` (override AVD via
/// `--dart-define=ANDROID_EMULATOR_ID=…`).
///
/// Intended inside a settings surface; uses a secondary button style.
class StartAndroidEmulatorCard extends StatefulWidget {
  const StartAndroidEmulatorCard({super.key});

  @override
  State<StartAndroidEmulatorCard> createState() =>
      _StartAndroidEmulatorCardState();
}

class _StartAndroidEmulatorCardState extends State<StartAndroidEmulatorCard> {
  bool _busy = false;

  Future<void> _onPressed() async {
    setState(() => _busy = true);
    final outcome = await startAndroidEmulator();
    if (!mounted) return;
    setState(() => _busy = false);
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        content: Text(outcome.message),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!canStartAndroidEmulatorFromHost) {
      return const SizedBox.shrink();
    }

    final scheme = Theme.of(context).colorScheme;

    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _busy ? null : _onPressed,
        icon: _busy
            ? SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: scheme.primary,
                ),
              )
            : const Icon(Icons.play_circle_outline_rounded, size: 20),
        label: Text(_busy ? 'Launching…' : 'Launch emulator'),
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.symmetric(
            horizontal: BrandSpacing.lg,
            vertical: BrandSpacing.md,
          ),
          alignment: Alignment.center,
        ),
      ),
    );
  }
}
