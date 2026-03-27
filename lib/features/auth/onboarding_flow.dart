import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

import '../main/main_app_screen.dart';
import '../../theme/brand_spacing.dart';
import 'viewmodel/phone_verification_viewmodel.dart';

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
      kind: _OnboardingStepKind.complete,
      icon: Icons.rocket_launch_rounded,
      title: 'You are all set',
      body:
          'Your enrollment is complete. You can add credentials, share with services, and manage everything from your vault.',
    ),
  ];

  final _auth = LocalAuthentication();
  final _passwordKey = GlobalKey<FormState>();
  final _phoneKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();

  int _index = 0;
  _BiometricState _biometricState = _BiometricState.idle;
  String? _biometricError;
  List<BiometricType> _availableBiometrics = [];

  final _phoneVm = PhoneVerificationViewModel();

  @override
  void initState() {
    super.initState();
    _phoneVm.addListener(_onPhoneVmChanged);
  }

  void _onPhoneVmChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _phoneVm.removeListener(_onPhoneVmChanged);
    _phoneVm.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  bool get _isLast => _index >= _steps.length - 1;

  _OnboardingStepKind get _kind => _steps[_index].kind;

  void _goToMain() {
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
      _OnboardingStepKind.liveness => 'Submit liveness check',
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
      _OnboardingStepKind.complete => 'Enter Ahadu',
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
          msg.contains('channel') ||
          msg.contains('Pigeon');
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

    if (_kind == _OnboardingStepKind.password) {
      if (!(_passwordKey.currentState?.validate() ?? false)) {
        HapticFeedback.selectionClick();
        return;
      }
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
        if (!(_phoneKey.currentState?.validate() ?? false)) {
          HapticFeedback.selectionClick();
          return;
        }
        // If OTP not yet sent, send it
        if (vm.status == OtpStatus.idle ||
            (vm.status == OtpStatus.error && _otpController.text.isEmpty)) {
          vm.sendOtp(_phoneController.text.trim());
          return;
        }
      }

      // OTP sent — verify
      if (vm.status == OtpStatus.otpSent || vm.status == OtpStatus.error) {
        if (!(_phoneKey.currentState?.validate() ?? false)) {
          HapticFeedback.selectionClick();
          return;
        }
        vm.verifyOtp(
          _phoneController.text.trim(),
          _otpController.text.trim(),
        );
        return;
      }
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
            Form(
              key: _passwordKey,
              child: TextFormField(
                key: const ValueKey('onboarding_password'),
                controller: _passwordController,
                obscureText: true,
                autocorrect: false,
                textInputAction: TextInputAction.done,
                decoration: _inputDecoration(theme, scheme, 'Password'),
                validator: (v) {
                  if (v == null || v.length < 8) {
                    return 'Use at least 8 characters';
                  }
                  return null;
                },
              ),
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
                  TextFormField(
                    key: const ValueKey('onboarding_phone'),
                    controller: _phoneController,
                    enabled: !otpSent,
                    keyboardType: TextInputType.phone,
                    autocorrect: false,
                    textInputAction: TextInputAction.next,
                    decoration: _inputDecoration(
                      theme,
                      scheme,
                      'Mobile number',
                      hint: '+251 9…',
                    ),
                    validator: (v) {
                      if (v == null || v.trim().length < 9) {
                        return 'Enter a valid phone number';
                      }
                      return null;
                    },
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
            if (_phoneVm.status == OtpStatus.otpSent) ...[
              SizedBox(height: BrandSpacing.sm),
              Text(
                'Code sent to ${_phoneController.text.trim()}',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.primary,
                ),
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
                        _phoneVm.status == OtpStatus.verifying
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
            ],
          ),
        ),
      ),
    );
  }
}
