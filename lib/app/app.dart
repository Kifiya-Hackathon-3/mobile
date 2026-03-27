import 'package:flutter/material.dart';

import '../features/auth/onboarding_flow.dart';
import '../features/auth/sign_in_flow.dart';
import '../features/splash/splash_screen.dart';
import '../theme/app_theme.dart';
import '../core/services/user_provider.dart';
import 'app_scroll_behavior.dart';
import 'app_settings.dart';
import 'system_ui_style.dart';

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  ThemeMode _themeMode = ThemeMode.light;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    applySystemUiForBrightness(_resolveBrightness());
    UserProvider.instance.load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() {
    if (_themeMode == ThemeMode.system) {
      applySystemUiForBrightness(_resolveBrightness());
    }
  }

  Brightness _resolveBrightness() {
    return switch (_themeMode) {
      ThemeMode.light => Brightness.light,
      ThemeMode.dark => Brightness.dark,
      ThemeMode.system =>
        WidgetsBinding.instance.platformDispatcher.platformBrightness,
    };
  }

  void _setThemeMode(ThemeMode mode) {
    setState(() => _themeMode = mode);
    applySystemUiForBrightness(_resolveBrightness());
  }

  Widget _splashScreen() {
    return SplashScreen(
      themeMode: _themeMode,
      onThemeModeChanged: _setThemeMode,
      onJoinAhadu: () {
        _navigatorKey.currentState?.push(
          MaterialPageRoute<void>(
            builder: (_) => const OnboardingFlow(),
          ),
        );
      },
      onSignIn: () {
        _navigatorKey.currentState?.push(
          MaterialPageRoute<void>(
            builder: (_) => const SignInFlow(),
          ),
        );
      },
    );
  }

  void _returnToSplash() {
    _navigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => _splashScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppSettings(
      themeMode: _themeMode,
      onThemeModeChanged: _setThemeMode,
      onSignOut: _returnToSplash,
      child: MaterialApp(
        navigatorKey: _navigatorKey,
        scrollBehavior: const AppScrollBehavior(),
        title: 'አሐዱ',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: _themeMode,
        home: _splashScreen(),
      ),
    );
  }
}
