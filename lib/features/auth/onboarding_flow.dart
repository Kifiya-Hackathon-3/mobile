import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

import '../main/main_app_screen.dart';
import '../../theme/brand_spacing.dart';
import 'viewmodel/phone_verification_viewmodel.dart';
import 'viewmodel/fayda_kyc_viewmodel.dart';
import 'viewmodel/liveness_viewmodel.dart';
import 'viewmodel/registration_viewmodel.dart';
import 'fayda_webview_page.dart';
import 'liveness_webview_page.dart';
import '../../core/network/wallet_api_client.dart';
import '../../core/services/user_provider.dart';
import '../../core/services/user_storage_service.dart';
import 'widgets/password_field.dart';
import 'widgets/ethiopia_phone_field.dart';

/// Multi-step onboarding: welcome → biometrics → liveness → password → phone → complete.
class OnboardingFlow extends StatefulWidget {
  const OnboardingFlow({super.key});

  @override
  State<OnboardingFlow> createState() => _OnboardingFlowState();
}

enum _OnboardingStepKind {
  welcome,
  biometrics,
  liveness,
  password,
  phone,
  nationalId,
  complete,
}

class _OnboardingStep {
  const _OnboardingStep({
    required this.kind,
    required this.title,
    required this.body,
    required this.icon,
  });

  final _OnboardingStepKind kind;
  final String title;
  final String body;
  final IconData icon;
}

enum _BiometricState { idle, authenticating, success, failed, unavailable }

class _OnboardingFlowState extends State<OnboardingFlow> {
  static const _steps = <_OnboardingStep>[
    _OnboardingStep(
      kind: _OnboardingStepKind.welcome,
      icon: Icons.waving_hand_rounded,
      title: 'Welcome to Ahadu',
      body:
          'We will set up your wallet: biometrics, a quick liveness check, a password, and phone verification.',
    ),
    _OnboardingStep(
      kind: _OnboardingStepKind.biometrics,
      icon: Icons.fingerprint_rounded,
      title: 'Biometric enrollment',
      body:
          'Use your fingerprint or face so only you can unlock Ahadu on this device. Data stays on your phone.',
    ),
    _OnboardingStep(
      kind: _OnboardingStepKind.liveness,
      icon: Icons.face_retouching_natural_outlined,
      title: 'Liveness verification',
      body:
          'Complete a short liveness capture so we know a real person is enrolling—not a photo or recording.',
    ),
    _OnboardingStep(
      kind: _OnboardingStepKind.password,
      icon: Icons.password_rounded,
      title: 'Create your password',
      body:
          'Choose a strong password for sign-in and recovery. You will use it with biometrics where supported.',
    ),
    _OnboardingStep(
      kind: _OnboardingStepKind.phone,
      icon: Icons.phone_android_rounded,
      title: 'Phone verification',
      body:
          'Enter your mobile number and the code we send. This links your account and helps with recovery.',
    ),
    _OnboardingStep(
      kind: _OnboardingStepKind.nationalId,
      icon: Icons.badge_outlined,
      title: 'Link your National ID',
      body:
          'Connect your Fayda national ID to verify your identity. Your information will be securely stored on your device.',
    ),
    _OnboardingStep(
      kind: _OnboardingStepKind.complete,
      icon: Icons.rocket_launch_rounded,
      title: 'You are all set',
      body:
          'Your enrollment is complete. You can add credentials, share with services, and manage everything from your vault.',
    ),
  ];

  final _auth = LocalAuthentication();
  final _phoneKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();

  int _index = 0;
  _BiometricState _biometricState = _BiometricState.idle;
  String? _biometricError;
  List<BiometricType> _availableBiometrics = [];

  final _phoneVm = PhoneVerificationViewModel();
  final _faydaVm = FaydaKycViewModel();
  final _livenessVm = LivenessViewModel();
  final _registrationVm = RegistrationViewModel();

  // Stores the password from the password step for use in registration
  String _savedPassword = '';

  // OTP resend cooldown
  static const _resendCooldown = 30;
  int _resendSecondsLeft = 0;
  Timer? _resendTimer;

  @override
  void initState() {
    super.initState();
    _phoneVm.addListener(_onVmChanged);
    _faydaVm.addListener(_onVmChanged);
    _livenessVm.addListener(_onVmChanged);
    _registrationVm.addListener(_onVmChanged);
  }

  void _onVmChanged() {
    if (!mounted) return;
    // Start cooldown the moment OTP is sent for the first time
    if (_phoneVm.status == OtpStatus.otpSent && _resendSecondsLeft == 0) {
      _startResendCooldown();
    }
    // Clear OTP input when wrong code entered
    if (_phoneVm.status == OtpStatus.error && _otpController.text.isNotEmpty) {
      _otpController.clear();
    }
    setState(() {});
  }

  @override
  void dispose() {
    _phoneVm.removeListener(_onVmChanged);
    _faydaVm.removeListener(_onVmChanged);
    _livenessVm.removeListener(_onVmChanged);
    _registrationVm.removeListener(_onVmChanged);
    _phoneVm.dispose();
    _faydaVm.dispose();
    _livenessVm.dispose();
    _registrationVm.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    _otpController.dispose();
    _resendTimer?.cancel();
    super.dispose();
  }

  void _startResendCooldown() {
    _resendTimer?.cancel();
    setState(() => _resendSecondsLeft = _resendCooldown);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) { t.cancel(); return; }
      setState(() {
        _resendSecondsLeft--;
        if (_resendSecondsLeft <= 0) t.cancel();
      });
    });
  }

  void _resendOtp() {
    _otpController.clear();
    _phoneVm.sendOtp(EthiopiaPhoneField.normalize(_phoneController.text));
    _startResendCooldown();
  }

  bool get _isLast => _index >= _steps.length - 1;

  _OnboardingStepKind get _kind => _steps[_index].kind;

  Future<void> _autoSignIn(String userId, String password) async {
    try {
      debugPrint('[Onboarding] _autoSignIn for userId=$userId');
      final dio = WalletApiClient.instance.dio;
      final response = await dio.post<dynamic>(
        '/v1/auth/sso/token',
        data: {'username': userId, 'password': password},
      );
      final data = response.data;
      if (data is Map) {
        final token = data['access_token'] as String? ??
            data['token'] as String? ??
            data['jwt'] as String?;
        if (token != null) {
          WalletApiClient.instance.setToken(token);
          await UserStorageService.instance.saveAccessToken(token);
          debugPrint('[Onboarding] auto sign-in token saved');
        }
      }
    } catch (e) {
      // Non-fatal — user can still use the app, token will be set on next sign-in
      debugPrint('[Onboarding] _autoSignIn failed (non-fatal): $e');
    }
  }

  void _goToMain() {
    // Sync Fayda user info into the global provider before navigating
    if (_faydaVm.userInfo != null) {
      UserProvider.instance.set(_faydaVm.userInfo!);
    }
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const MainAppScreen()),
      (_) => false,
    );
  }

  String get _primaryLabel {
    return switch (_kind) {
      _OnboardingStepKind.welcome => 'Next',
      _OnboardingStepKind.biometrics => switch (_biometricState) {
          _BiometricState.idle => 'Enroll biometrics',
          _BiometricState.authenticating => 'Authenticating…',
          _BiometricState.success => 'Continue',
          _BiometricState.failed => 'Try again',
          _BiometricState.unavailable => 'Skip',
        },
      _OnboardingStepKind.liveness => switch (_livenessVm.status) {
          LivenessStatus.idle => 'Start liveness check',
          LivenessStatus.running => 'In progress…',
          LivenessStatus.passed => 'Continue',
          LivenessStatus.failed => 'Try again',
          LivenessStatus.skipped => 'Continue',
        },
      _OnboardingStepKind.password => 'Submit password',
      _OnboardingStepKind.phone => switch (_phoneVm.status) {
          OtpStatus.idle => 'Send code',
          OtpStatus.sendingOtp => 'Sending…',
          OtpStatus.otpSent => 'Verify code',
          OtpStatus.verifying => 'Verifying…',
          OtpStatus.verified => 'Continue',
          OtpStatus.error =>
            _phoneVm.status == OtpStatus.error && _otpController.text.isNotEmpty
                ? 'Retry verification'
                : 'Send code',
        },
      _OnboardingStepKind.nationalId => switch (_faydaVm.status) {
          FaydaKycStatus.idle => 'Verify with Fayda',
          FaydaKycStatus.initiating => 'Starting…',
          FaydaKycStatus.waitingForAuth => 'Waiting for verification…',
          FaydaKycStatus.polling => 'Checking…',
          FaydaKycStatus.completed => 'Continue',
          FaydaKycStatus.failed => 'Try again',
        },
      _OnboardingStepKind.complete => switch (_registrationVm.status) {
          RegistrationStatus.idle => 'Register & Enter Ahadu',
          RegistrationStatus.loading => 'Registering…',
          RegistrationStatus.success => 'Enter Ahadu',
          RegistrationStatus.error => 'Retry registration',
        },
    };
  }

  Future<void> _enrollBiometrics() async {
    setState(() {
      _biometricState = _BiometricState.authenticating;
      _biometricError = null;
    });

    try {
      final canCheck = await _auth.canCheckBiometrics;
      final isDeviceSupported = await _auth.isDeviceSupported();

      if (!canCheck && !isDeviceSupported) {
        if (!mounted) return;
        setState(() {
          _biometricState = _BiometricState.unavailable;
          _biometricError =
              'Biometrics not available on this device. You can skip this step.';
        });
        return;
      }

      _availableBiometrics = await _auth.getAvailableBiometrics();

      // On Samsung and some Android devices, canCheckBiometrics may be false
      // but the device still supports authentication via PIN/pattern/fingerprint.
      // Just go ahead and call authenticate — the OS handles the rest.
      final authenticated = await _auth.authenticate(
        localizedReason: 'Enroll your biometrics to secure Ahadu',
        options: const AuthenticationOptions(
          stickyAuth: true,
          // Allow PIN/pattern fallback — important for Samsung devices
          // where canCheckBiometrics can report false despite having fingerprint
          biometricOnly: false,
        ),
      );

      if (!mounted) return;

      if (authenticated) {
        HapticFeedback.mediumImpact();
        setState(() => _biometricState = _BiometricState.success);
      } else {
        setState(() {
          _biometricState = _BiometricState.failed;
          _biometricError = 'Authentication was not completed. Please try again.';
        });
      }
    } on PlatformException catch (e) {
      if (!mounted) return;
      final msg = e.message ?? '';
      final code = e.code;
      // NotAvailable / NotEnrolled = device issue → unavailable
      // Other codes (e.g. LockedOut, PasscodeNotSet) = retry-able
      final isUnavailable = code == 'NotAvailable' ||
          code == 'NotEnrolled' ||
          code == 'PasscodeNotSet' ||
          code == 'no_fragment_activity' ||
          msg.toLowerCase().contains('channel') ||
          msg.toLowerCase().contains('pigeon') ||
          msg.toLowerCase().contains('missingplugin');
      setState(() {
        _biometricState =
            isUnavailable ? _BiometricState.unavailable : _BiometricState.failed;
        _biometricError = msg.isNotEmpty
            ? msg
            : 'Biometric authentication failed. ($code)';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _biometricState = _BiometricState.failed;
        _biometricError = 'Unexpected error: $e';
      });
    }
  }

  void _primaryPressed() {
    if (_kind == _OnboardingStepKind.biometrics) {
      if (_biometricState == _BiometricState.authenticating) return;
      if (_biometricState == _BiometricState.success ||
          _biometricState == _BiometricState.unavailable) {
        HapticFeedback.lightImpact();
        setState(() => _index++);
        return;
      }
      _enrollBiometrics();
      return;
    }

    if (_kind == _OnboardingStepKind.liveness) {
      if (_livenessVm.status == LivenessStatus.running) return;
      if (_livenessVm.status == LivenessStatus.passed ||
          _livenessVm.status == LivenessStatus.skipped) {
        HapticFeedback.lightImpact();
        setState(() => _index++);
        return;
      }
      // idle or failed — open the WebView
      _livenessVm.reset();
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => LivenessWebViewPage(
            viewModel: _livenessVm,
            onPassed: () {
              Navigator.of(context).pop();
              HapticFeedback.mediumImpact();
            },
            onFailed: () => Navigator.of(context).pop(),
          ),
        ),
      );
      return;
    }

    if (_kind == _OnboardingStepKind.password) {
      if (!PasswordField.isValid(_passwordController.text)) {
        HapticFeedback.selectionClick();
        return;
      }
      // Save password for use in registration
      _savedPassword = _passwordController.text;
    }
    if (_kind == _OnboardingStepKind.phone) {
      final vm = _phoneVm;
      if (vm.status == OtpStatus.sendingOtp || vm.status == OtpStatus.verifying) return;

      if (vm.status == OtpStatus.verified) {
        HapticFeedback.lightImpact();
        setState(() => _index++);
        return;
      }

      if (vm.status == OtpStatus.idle || vm.status == OtpStatus.error) {
        // Validate phone field first
        if (!EthiopiaPhoneField.isValid(_phoneController.text)) {
          HapticFeedback.selectionClick();
          return;
        }
        // If OTP not yet sent, send it
        if (vm.status == OtpStatus.idle ||
            (vm.status == OtpStatus.error && _otpController.text.isEmpty)) {
          vm.sendOtp(EthiopiaPhoneField.normalize(_phoneController.text));
          return;
        }
      }

      // OTP sent — verify
      if (vm.status == OtpStatus.otpSent || vm.status == OtpStatus.error) {
        if (_otpController.text.trim().length < 4) {
          HapticFeedback.selectionClick();
          return;
        }
        vm.verifyOtp(
          EthiopiaPhoneField.normalize(_phoneController.text),
          _otpController.text.trim(),
        );
        return;
      }
      return;
    }

    if (_kind == _OnboardingStepKind.nationalId) {
      final vm = _faydaVm;
      if (vm.status == FaydaKycStatus.initiating ||
          vm.status == FaydaKycStatus.waitingForAuth ||
          vm.status == FaydaKycStatus.polling) { return; }

      if (vm.status == FaydaKycStatus.completed) {
        HapticFeedback.lightImpact();
        setState(() => _index++);
        return;
      }

      // idle or failed — start transaction
      vm.initTransaction().then((_) {
        if (!mounted) return;
        if (vm.transaction == null) return;
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => FaydaWebViewPage(
              authorizationUrl: vm.transaction!.authorizationUrl,
              viewModel: vm,
              onCompleted: () {
                Navigator.of(context).pop();
                HapticFeedback.mediumImpact();
              },
              onFailed: () => Navigator.of(context).pop(),
            ),
          ),
        );
      });
      return;
    }

    if (_kind == _OnboardingStepKind.complete) {
      // If already registered successfully, just go to main
      if (_registrationVm.status == RegistrationStatus.success) {
        _goToMain();
        return;
      }
      // If loading, do nothing
      if (_registrationVm.status == RegistrationStatus.loading) return;
      // Register now (idle or retry after error)
      final fullName = _faydaVm.userInfo?.nameEn ??
          (_phoneController.text.trim().isNotEmpty
              ? _phoneController.text.trim()
              : 'Ahadu User');
      _registrationVm.register(
        fullName: fullName,
        password: _savedPassword,
      ).then((_) async {
        if (!mounted) return;
        if (_registrationVm.status == RegistrationStatus.success) {
          final user = _registrationVm.user;
          // Use keycloak_sub as the SSO username; fall back to id if absent
          final ssoUsername = (user?.keycloakSub.isNotEmpty == true)
              ? user!.keycloakSub
              : user?.id ?? '';
          if (ssoUsername.isNotEmpty) {
            await UserStorageService.instance.saveRegisteredUserId(ssoUsername);
          }
          // Save the wallet's own id separately for display (card, profile)
          final walletId = user?.id ?? '';
          if (walletId.isNotEmpty) {
            await UserStorageService.instance.saveWalletId(walletId);
          }
          final phone = EthiopiaPhoneField.normalize(_phoneController.text.trim());
          if (phone.isNotEmpty) {
            await UserStorageService.instance.saveRegisteredPhone(phone);
          }
          // Save password to secure storage for auto sign-in (encrypted)
          if (_savedPassword.isNotEmpty) {
            await UserStorageService.instance.saveCredentialPassword(_savedPassword);
          }
          // Auto sign-in so the token is available immediately after registration
          if (ssoUsername.isNotEmpty) {
            await _autoSignIn(ssoUsername, _savedPassword);
          }
          HapticFeedback.mediumImpact();
          _goToMain();
        }
      });
      return;
    }

    HapticFeedback.lightImpact();
    if (_isLast) {
      _goToMain();
    } else {
      setState(() => _index++);
    }
  }

  void _back() {
    HapticFeedback.selectionClick();
    if (_index > 0) {
      setState(() {
        _index--;
        if (_kind == _OnboardingStepKind.biometrics) {
          // Reset biometric state when navigating back to it
          _biometricState = _BiometricState.idle;
          _biometricError = null;
        }
      });
    } else {
      Navigator.of(context).pop();
    }
  }

  InputDecoration _inputDecoration(
    ThemeData theme,
    ColorScheme scheme,
    String label, {
    String? hint,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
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
    );
  }

  String get _biometricLabel {
    if (_availableBiometrics.contains(BiometricType.fingerprint)) {
      return 'Fingerprint';
    }
    if (_availableBiometrics.contains(BiometricType.face)) {
      return 'Face ID';
    }
    return 'Device biometrics';
  }

  Widget _buildLivenessContent(
    ThemeData theme,
    ColorScheme scheme,
    _OnboardingStep step,
    Widget iconBlock,
    Widget titleText,
    Widget bodyText,
  ) {
    final status = _livenessVm.status;
    final passed = status == LivenessStatus.passed;
    final failed = status == LivenessStatus.failed;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: passed
                  ? scheme.primaryContainer
                  : failed
                      ? scheme.errorContainer
                      : scheme.primaryContainer.withValues(
                          alpha: scheme.brightness == Brightness.dark
                              ? 0.35
                              : 0.55,
                        ),
            ),
            child: Padding(
              padding: EdgeInsets.all(BrandSpacing.lg + BrandSpacing.sm),
              child: Icon(
                passed
                    ? Icons.check_circle_rounded
                    : failed
                        ? Icons.error_outline_rounded
                        : step.icon,
                size: 56,
                color: passed
                    ? scheme.onPrimaryContainer
                    : failed
                        ? scheme.onErrorContainer
                        : scheme.onPrimaryContainer,
              ),
            ),
          ),
        ),
        SizedBox(height: BrandSpacing.sectionLo),
        Text(
          passed
              ? 'Liveness verified'
              : failed
                  ? 'Liveness failed'
                  : step.title,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.35,
            height: 1.25,
          ),
        ),
        SizedBox(height: BrandSpacing.md),
        Text(
          passed
              ? 'Real-person check passed. Tap Continue to proceed.'
              : failed
                  ? (_livenessVm.result?.message ??
                      'Check failed. Tap "Try again".')
                  : step.body,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: scheme.onSurfaceVariant,
            height: 1.5,
          ),
        ),
        if (passed && _livenessVm.result?.score != null) ...[
          SizedBox(height: BrandSpacing.sm),
          Text(
            'Score: ${_livenessVm.result!.score}',
            textAlign: TextAlign.center,
            style: theme.textTheme.labelMedium?.copyWith(
              color: scheme.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildBiometricContent(
    ThemeData theme,
    ColorScheme scheme,
    _OnboardingStep step,
  ) {
    final iconBlock = Center(
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: _biometricState == _BiometricState.success
              ? scheme.primaryContainer
              : _biometricState == _BiometricState.failed
                  ? scheme.errorContainer
                  : scheme.primaryContainer.withValues(
                      alpha:
                          scheme.brightness == Brightness.dark ? 0.35 : 0.55,
                    ),
        ),
        child: Padding(
          padding: EdgeInsets.all(BrandSpacing.lg + BrandSpacing.sm),
          child: _biometricState == _BiometricState.authenticating
              ? SizedBox(
                  width: 56,
                  height: 56,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    color: scheme.onPrimaryContainer,
                  ),
                )
              : Icon(
                  _biometricState == _BiometricState.success
                      ? Icons.check_circle_rounded
                      : _biometricState == _BiometricState.failed
                          ? Icons.error_outline_rounded
                          : step.icon,
                  size: 56,
                  color: _biometricState == _BiometricState.success
                      ? scheme.onPrimaryContainer
                      : _biometricState == _BiometricState.failed
                          ? scheme.onErrorContainer
                          : scheme.onPrimaryContainer,
                ),
        ),
      ),
    );

    final titleText = Text(
      _biometricState == _BiometricState.success
          ? 'Biometrics enrolled'
          : _biometricState == _BiometricState.unavailable
              ? 'Biometrics unavailable'
              : step.title,
      textAlign: TextAlign.center,
      style: theme.textTheme.headlineSmall?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.35,
        height: 1.25,
      ),
    );

    final bodyText = Text(
      _biometricState == _BiometricState.success
          ? '$_biometricLabel verified successfully. Your device will be used to secure Ahadu.'
          : _biometricState == _BiometricState.unavailable
              ? _biometricError ?? 'Biometrics are not available.'
              : step.body,
      textAlign: TextAlign.center,
      style: theme.textTheme.bodyLarge?.copyWith(
        color: scheme.onSurfaceVariant,
        height: 1.5,
      ),
    );

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        iconBlock,
        SizedBox(height: BrandSpacing.sectionLo),
        titleText,
        SizedBox(height: BrandSpacing.md),
        bodyText,
        if (_biometricError != null &&
            _biometricState == _BiometricState.failed) ...[
          SizedBox(height: BrandSpacing.md),
          Text(
            _biometricError!,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.error,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildNationalIdContent(
    ThemeData theme,
    ColorScheme scheme,
    _OnboardingStep step,
  ) {
    final status = _faydaVm.status;
    final isCompleted = status == FaydaKycStatus.completed;
    final isFailed = status == FaydaKycStatus.failed;

    final iconData = isCompleted
        ? Icons.verified_rounded
        : isFailed
            ? Icons.error_outline_rounded
            : step.icon;
    final iconColor = isCompleted
        ? scheme.onPrimaryContainer
        : isFailed
            ? scheme.onErrorContainer
            : scheme.onPrimaryContainer;
    final bgColor = isCompleted
        ? scheme.primaryContainer
        : isFailed
            ? scheme.errorContainer
            : scheme.primaryContainer.withValues(
                alpha: scheme.brightness == Brightness.dark ? 0.35 : 0.55,
              );

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: DecoratedBox(
            decoration: BoxDecoration(shape: BoxShape.circle, color: bgColor),
            child: Padding(
              padding: EdgeInsets.all(BrandSpacing.lg + BrandSpacing.sm),
              child: Icon(iconData, size: 56, color: iconColor),
            ),
          ),
        ),
        SizedBox(height: BrandSpacing.sectionLo),
        Text(
          isCompleted
              ? 'Identity verified'
              : isFailed
                  ? 'Verification failed'
                  : step.title,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.35,
            height: 1.25,
          ),
        ),
        SizedBox(height: BrandSpacing.md),
        Text(
          isCompleted
              ? 'Your Fayda national ID has been verified and stored securely on your device.'
              : isFailed
                  ? (_faydaVm.errorMessage ?? 'Verification failed. Tap "Try again".')
                  : step.body,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: scheme.onSurfaceVariant,
            height: 1.5,
          ),
        ),
        if (isCompleted && _faydaVm.userInfo != null) ...[
          SizedBox(height: BrandSpacing.lg),
          Container(
            padding: EdgeInsets.all(BrandSpacing.md),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: 0.45),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _infoRow(theme, scheme, Icons.person_rounded,
                    _faydaVm.userInfo!.nameEn),
                _infoRow(theme, scheme, Icons.cake_rounded,
                    _faydaVm.userInfo!.birthdate),
                _infoRow(theme, scheme, Icons.location_on_rounded,
                    _faydaVm.userInfo!.addressEn),
                _infoRow(theme, scheme, Icons.phone_rounded,
                    _faydaVm.userInfo!.phoneNumber),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _infoRow(
      ThemeData theme, ColorScheme scheme, IconData icon, String value) {
    if (value.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(bottom: BrandSpacing.xs),
      child: Row(
        children: [
          Icon(icon, size: 16, color: scheme.primary),
          SizedBox(width: BrandSpacing.sm),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepContent(
    ThemeData theme,
    ColorScheme scheme,
    _OnboardingStep step,
  ) {
    final iconBlock = Center(
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: scheme.primaryContainer.withValues(
            alpha: scheme.brightness == Brightness.dark ? 0.35 : 0.55,
          ),
        ),
        child: Padding(
          padding: EdgeInsets.all(BrandSpacing.lg + BrandSpacing.sm),
          child: Icon(
            step.icon,
            size: 56,
            color: scheme.onPrimaryContainer,
          ),
        ),
      ),
    );

    final titleText = Text(
      step.title,
      textAlign: TextAlign.center,
      style: theme.textTheme.headlineSmall?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.35,
        height: 1.25,
      ),
    );

    final bodyText = Text(
      step.body,
      textAlign: TextAlign.center,
      style: theme.textTheme.bodyLarge?.copyWith(
        color: scheme.onSurfaceVariant,
        height: 1.5,
      ),
    );

    switch (step.kind) {
      case _OnboardingStepKind.biometrics:
        return _buildBiometricContent(theme, scheme, step);
      case _OnboardingStepKind.liveness:
        return _buildLivenessContent(theme, scheme, step, iconBlock, titleText, bodyText);
      case _OnboardingStepKind.nationalId:
        return _buildNationalIdContent(theme, scheme, step);
      case _OnboardingStepKind.password:
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            iconBlock,
            SizedBox(height: BrandSpacing.sectionLo),
            titleText,
            SizedBox(height: BrandSpacing.md),
            bodyText,
            SizedBox(height: BrandSpacing.lg),
            PasswordField(
              controller: _passwordController,
              labelText: 'Password',
            ),
          ],
        );
      case _OnboardingStepKind.phone:
        final otpSent = _phoneVm.status == OtpStatus.otpSent ||
            _phoneVm.status == OtpStatus.verifying ||
            _phoneVm.status == OtpStatus.verified ||
            (_phoneVm.status == OtpStatus.error && _otpController.text.isNotEmpty);
        final verified = _phoneVm.status == OtpStatus.verified;
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            iconBlock,
            SizedBox(height: BrandSpacing.sectionLo),
            verified
                ? Text(
                    'Phone verified',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.35,
                      height: 1.25,
                    ),
                  )
                : titleText,
            SizedBox(height: BrandSpacing.md),
            verified
                ? Text(
                    'Your phone number has been verified successfully.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.5,
                    ),
                  )
                : bodyText,
            SizedBox(height: BrandSpacing.lg),
            Form(
              key: _phoneKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  EthiopiaPhoneField(
                    controller: _phoneController,
                    enabled: !otpSent,
                  ),
                  if (otpSent) ...[
                    SizedBox(height: BrandSpacing.md),
                    TextFormField(
                      key: const ValueKey('onboarding_otp'),
                      controller: _otpController,
                      enabled: !verified,
                      keyboardType: TextInputType.number,
                      autocorrect: false,
                      autofocus: true,
                      maxLength: 6,
                      textInputAction: TextInputAction.done,
                      decoration: _inputDecoration(
                        theme,
                        scheme,
                        'Verification code',
                        hint: '6-digit code',
                      ).copyWith(counterText: ''),
                      validator: (v) {
                        if (v == null || v.trim().length != 6) {
                          return 'Enter the 6-digit code';
                        }
                        return null;
                      },
                    ),
                  ],
                ],
              ),
            ),
            if (_phoneVm.errorMessage != null) ...[
              SizedBox(height: BrandSpacing.sm),
              Text(
                _phoneVm.errorMessage!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.error,
                ),
              ),
            ],
            if (_phoneVm.status == OtpStatus.otpSent ||
                (_phoneVm.status == OtpStatus.error && _otpController.text.isEmpty)) ...[
              SizedBox(height: BrandSpacing.sm),
              Text(
                'Code sent to ${_phoneController.text.trim()}',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.primary,
                ),
              ),
            ],
            if (_resendSecondsLeft > 0 ||
                _phoneVm.status == OtpStatus.otpSent ||
                _phoneVm.status == OtpStatus.verifying ||
                _phoneVm.status == OtpStatus.verified ||
                _phoneVm.status == OtpStatus.error) ...[
              SizedBox(height: BrandSpacing.sm),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    "Didn't receive a code? ",
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  _resendSecondsLeft > 0
                      ? Text(
                          'Resend in ${_resendSecondsLeft}s',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        )
                      : GestureDetector(
                          onTap: _resendOtp,
                          child: Text(
                            'Resend',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.primary,
                              fontWeight: FontWeight.w700,
                              decoration: TextDecoration.underline,
                              decorationColor: scheme.primary,
                            ),
                          ),
                        ),
                ],
              ),
            ],
          ],
        );
      case _OnboardingStepKind.complete:
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            iconBlock,
            SizedBox(height: BrandSpacing.sectionLo),
            titleText,
            SizedBox(height: BrandSpacing.md),
            bodyText,
            if (_registrationVm.status == RegistrationStatus.loading) ...[
              SizedBox(height: BrandSpacing.lg),
              const Center(child: CircularProgressIndicator()),
              SizedBox(height: BrandSpacing.sm),
              Text(
                'Creating your account…',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
            if (_registrationVm.status == RegistrationStatus.error) ...[
              SizedBox(height: BrandSpacing.md),
              Text(
                _registrationVm.errorMessage ?? 'Registration failed.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: scheme.error),
              ),
            ],
          ],
        );
      default:
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            iconBlock,
            SizedBox(height: BrandSpacing.sectionLo),
            titleText,
            SizedBox(height: BrandSpacing.md),
            bodyText,
          ],
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final step = _steps[_index];

    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: scheme.surface,
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: _back,
          tooltip: 'Back',
        ),
        title: Text(
          'Join Ahadu',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            BrandSpacing.lg,
            BrandSpacing.md,
            BrandSpacing.lg,
            BrandSpacing.sectionLo,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: List.generate(_steps.length, (i) {
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: i < _steps.length - 1 ? BrandSpacing.xs : 0,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(2),
                        child: LinearProgressIndicator(
                          value: i <= _index ? 1 : 0,
                          minHeight: 4,
                          backgroundColor: scheme.outlineVariant.withValues(
                            alpha: 0.35,
                          ),
                          color: scheme.secondary,
                        ),
                      ),
                    ),
                  );
                }),
              ),
              SizedBox(height: BrandSpacing.xs),
              Text(
                'Step ${_index + 1} of ${_steps.length}',
                textAlign: TextAlign.center,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: BrandSpacing.sectionLo),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: constraints.maxHeight,
                        ),
                        child: _buildStepContent(theme, scheme, step),
                      ),
                    );
                  },
                ),
              ),
              SizedBox(height: BrandSpacing.lg),
              FilledButton(
                onPressed: _biometricState == _BiometricState.authenticating ||
                        _phoneVm.status == OtpStatus.sendingOtp ||
                        _phoneVm.status == OtpStatus.verifying ||
                        _faydaVm.status == FaydaKycStatus.initiating ||
                        _faydaVm.status == FaydaKycStatus.waitingForAuth ||
                        _faydaVm.status == FaydaKycStatus.polling ||
                        _livenessVm.status == LivenessStatus.running ||
                        _registrationVm.status == RegistrationStatus.loading
                    ? null
                    : _primaryPressed,
                style: FilledButton.styleFrom(
                  backgroundColor: scheme.secondary,
                  foregroundColor: scheme.onSecondary,
                  minimumSize: const Size.fromHeight(52),
                  padding: EdgeInsets.symmetric(horizontal: BrandSpacing.sm),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4 * BrandSpacing.u),
                  ),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _primaryLabel,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: scheme.onSecondary,
                    ),
                  ),
                ),
              ),
              // Skip button — only shown on liveness step when not yet passed
              if (_kind == _OnboardingStepKind.liveness &&
                  _livenessVm.status != LivenessStatus.passed &&
                  _livenessVm.status != LivenessStatus.skipped &&
                  _livenessVm.status != LivenessStatus.running) ...[
                SizedBox(height: BrandSpacing.sm),
                TextButton(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    _livenessVm.skip();
                    setState(() => _index++);
                  },
                  child: Text(
                    'Skip for now',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
