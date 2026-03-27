import 'package:flutter/widgets.dart';

import 'app/system_ui_style.dart';

void bootstrapApp() {
  WidgetsFlutterBinding.ensureInitialized();
  applySystemUiForPlatformBrightness();
}
