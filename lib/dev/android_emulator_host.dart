import 'android_emulator_start_outcome.dart';
import 'android_emulator_host_stub.dart'
    if (dart.library.io) 'android_emulator_host_io.dart' as host;

export 'android_emulator_start_outcome.dart';

bool get canStartAndroidEmulatorFromHost =>
    host.canStartAndroidEmulatorFromHost;

Future<AndroidEmulatorStartOutcome> startAndroidEmulator() =>
    host.startAndroidEmulator();
