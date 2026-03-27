import 'dart:io';

import 'android_emulator_start_outcome.dart';

/// AVD id from `flutter emulators`. Override with:
/// `--dart-define=ANDROID_EMULATOR_ID=other_avd`
const String _kEmulatorId = String.fromEnvironment(
  'ANDROID_EMULATOR_ID',
  defaultValue: 'flutter_api36',
);

bool get canStartAndroidEmulatorFromHost =>
    Platform.isLinux || Platform.isWindows || Platform.isMacOS;

Future<AndroidEmulatorStartOutcome> startAndroidEmulator() async {
  if (!canStartAndroidEmulatorFromHost) {
    return const AndroidEmulatorStartOutcome(
      ok: false,
      message: 'Use a desktop OS to start the Android emulator from here.',
    );
  }

  try {
    await Process.start(
      'flutter',
      ['emulators', '--launch', _kEmulatorId],
      mode: ProcessStartMode.detached,
      runInShell: true,
      environment: Platform.environment,
    );
    return AndroidEmulatorStartOutcome(
      ok: true,
      message: 'Starting emulator "$_kEmulatorId"...',
    );
  } on ProcessException catch (e) {
    return AndroidEmulatorStartOutcome(
      ok: false,
      message: 'Could not run Flutter (${e.message}). '
          'Ensure `flutter` is on PATH for this app.',
    );
  } catch (e) {
    return AndroidEmulatorStartOutcome(
      ok: false,
      message: e.toString(),
    );
  }
}
