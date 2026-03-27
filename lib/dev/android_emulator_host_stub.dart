// Web / non-IO: host emulator control is unavailable.

import 'android_emulator_start_outcome.dart';

bool get canStartAndroidEmulatorFromHost => false;

Future<AndroidEmulatorStartOutcome> startAndroidEmulator() async {
  return const AndroidEmulatorStartOutcome(
    ok: false,
    message:
        'Starting the emulator from the app is not available on this platform.',
  );
}
