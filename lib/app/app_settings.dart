import 'package:flutter/material.dart';

/// Holds app-wide settings so routes (e.g. [MainAppScreen]) see live values after
/// [MaterialApp] rebuilds — [MaterialPageRoute] builders are not re-run on setState.
class AppSettings extends InheritedWidget {
  const AppSettings({
    super.key,
    required this.themeMode,
    required this.onThemeModeChanged,
    required this.onSignOut,
    required super.child,
  });

  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  /// Clears navigation and returns to the first splash carousel screen.
  final VoidCallback onSignOut;

  static AppSettings of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppSettings>();
    assert(scope != null, 'AppSettings not found in context');
    return scope!;
  }

  @override
  bool updateShouldNotify(covariant AppSettings oldWidget) {
    return themeMode != oldWidget.themeMode ||
        onSignOut != oldWidget.onSignOut;
  }
}
