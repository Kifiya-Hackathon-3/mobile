import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

import '../main/main_app_screen.dart';
import '../../core/network/wallet_api_client.dart';
import 'repository/registration_repository.dart';
import '../../core/services/user_storage_service.dart';
import '../../theme/brand_spacing.dart';
import 'liveness_webview_page.dart';
import 'repository/otp_repository.dart';
import 'viewmodel/liveness_viewmodel.dart';
import 'widgets/ethiopia_phone_field.dart';
import 'widgets/password_field.dart';

/// Sign-in flow: biometric → liveness → OTP → password → POST /v1/auth/sso/token
class SignInFlow extends StatefulWidget {
  const SignInFlow({super.key});

  @override
  State<SignInFlow> createState() => _SignInFlowState();
}

enum _SignInStep { biometric, liveness, phone, otp, password }

enum _SignInStatus { idle, loading, error, success }

class _SignInFlowState extends State<SignInFlow> {
  _SignInStep _step = _SignInStep.biometric;
  _SignInStatus _status = _SignInStatus.idle;
  String? _errorMsg;

  // Biometric
  final _localAuth = LocalAuthentication();

  // Liveness
  final _livenessVm = LivenessViewModel();

  // OTP
  final _otpController = TextEditingController();
  final _phoneInputController = TextEditingController();
  String _phone = '';
  bool _otpSent = false;

  // Password
  final _passwordController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadPhone();
    _livenessVm.addListener(_onLivenessChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _triggerBiometric());
  }

  void _onLivenessChanged() {
    if (!mounted) return;
    final status = _livenessVm.status;
    if (status == LivenessStatus.passed || status == LivenessStatus.skipped) {
      setState(() {
        _step = _SignInStep.phone.index <= _step.index ? _step : _SignInStep.phone;
      });
      // move to next step after liveness
      if (_phone.isNotEmpty) {
        setState(() => _step = _SignInStep.otp);
        _sendOtp();
      } else {
        setState(() => _step = _SignInStep.phone);
      }
    } else if (status == LivenessStatus.failed) {
      setState(() {
        _errorMsg = 'Liveness check failed. Please try again.';
        _step = _SignInStep.liveness;
      });
    }
  }

  Future<void> _loadPhone() async {
    final phone = await UserStorageService.instance.loadRegisteredPhone();
    if (mounted) {
      setState(() => _phone = phone ?? '');
      _phoneInputController.text = phone ?? '';
    }
  }

  void _afterBiometric() {
    setState(() {
      _status = _SignInStatus.idle;
      _step = _SignInStep.liveness;
      _errorMsg = null;
    });
  }

  Future<void> _triggerBiometric() async {
    setState(() {
      _status = _SignInStatus.loading;
      _errorMsg = null;
    });
    try {
      final canCheck = await _localAuth.canCheckBiometrics;
      final isDeviceSupported = await _localAuth.isDeviceSupported();
      if (!canCheck && !isDeviceSupported) {
        // No biometrics — proceed based on whether phone is known
        _afterBiometric();
        return;
      }
      final authenticated = await _localAuth.authenticate(
        localizedReason: 'Confirm your identity to sign in',
        options: const AuthenticationOptions(
          biometricOnly: false,
          stickyAuth: true,
        ),
      );
      if (!mounted) return;
      if (authenticated) {
        _afterBiometric();
      } else {
        setState(() {
          _status = _SignInStatus.error;
          _errorMsg = 'Biometric not confirmed. Try again.';
        });
      }
    } on PlatformException catch (e) {
      if (!mounted) return;
      final code = e.code;
      // Device has no biometrics or none enrolled — skip silently
      if (code == 'NotAvailable' ||
          code == 'NotEnrolled' ||
          code == 'PasscodeNotSet' ||
          code == 'no_fragment_activity') {
        _afterBiometric();
      } else {
        setState(() {
          _status = _SignInStatus.error;
          _errorMsg = 'Biometric error. Try again.';
        });
      }
    } catch (e) {
      if (!mounted) return;
      // Any channel/Pigeon error = no hardware — skip
      final msg = e.toString().toLowerCase();
      if (msg.contains('pigeon') || msg.contains('channel') || msg.contains('missingplugin')) {
        _afterBiometric();
      } else {
        setState(() {
          _status = _SignInStatus.error;
          _errorMsg = 'Biometric error. Try again.';
        });
      }
    }
  }

  void _submitPhone() {
    final raw = _phoneInputController.text.trim();
    if (!EthiopiaPhoneField.isValid(raw)) {
      setState(() => _errorMsg = 'Enter a valid Ethiopian phone number.');
      return;
    }
    final phone = EthiopiaPhoneField.normalize(raw);
    setState(() {
      _phone = phone;
      _step = _SignInStep.otp;
      _status = _SignInStatus.idle;
      _errorMsg = null;
    });
    // Save for future logins
    UserStorageService.instance.saveRegisteredPhone(phone);
    _sendOtp();
  }

  Future<void> _sendOtp() async {
    setState(() {
      _status = _SignInStatus.loading;
      _errorMsg = null;
    });
    try {
      await OtpRepository.instance.sendOtp(_phone);
      if (!mounted) return;
      setState(() {
        _otpSent = true;
        _status = _SignInStatus.idle;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _status = _SignInStatus.error;
        _errorMsg = 'Failed to send OTP. Check your number.';
        _otpSent = true; // still allow manual entry
      });
    }
  }

  Future<void> _verifyOtp() async {
    final otp = _otpController.text.trim();
    if (otp.isEmpty) {
      setState(() => _errorMsg = 'Enter the OTP code.');
      return;
    }
    if (_phone.isEmpty) {
      // No phone stored — skip OTP verification
      setState(() {
        _step = _SignInStep.password;
        _status = _SignInStatus.idle;
        _errorMsg = null;
      });
      return;
    }
    setState(() {
      _status = _SignInStatus.loading;
      _errorMsg = null;
    });
    try {
      final ok = await OtpRepository.instance.verifyOtp(_phone, otp);
      if (!mounted) return;
      if (ok) {
        setState(() {
          _step = _SignInStep.password;
          _status = _SignInStatus.idle;
          _errorMsg = null;
        });
      } else {
        _otpController.clear();
        setState(() {
          _status = _SignInStatus.error;
          _errorMsg = 'Incorrect code. Please try again.';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _status = _SignInStatus.error;
        _errorMsg = 'OTP verification failed.';
      });
    }
  }

  Future<void> _signIn() async {
    final password = _passwordController.text.trim();
    if (password.isEmpty) {
      setState(() => _errorMsg = 'Enter your password.');
      return;
    }
    final userId = await UserStorageService.instance.loadRegisteredUserId();
    if (userId == null || userId.isEmpty) {
      setState(() {
        _status = _SignInStatus.error;
        _errorMsg = 'No registered account found on this device.';
      });
      return;
    }
    setState(() {
      _status = _SignInStatus.loading;
      _errorMsg = null;
    });
    try {
      final dio = WalletApiClient.instance.dio;
      final response = await dio.post(
        '/v1/auth/sso/token',
        data: {'username': userId, 'password': password},
      );
      if (!mounted) return;
      final data = response.data;
      // Store access token if returned
      if (data is Map) {
        final token = data['access_token'] as String? ??
            data['token'] as String? ??
            data['jwt'] as String?;
        if (token != null) {
          WalletApiClient.instance.setToken(token);
          await UserStorageService.instance.saveAccessToken(token);
        }
        // Save password so IssuerRepository can auto sign-in on future sessions
        await UserStorageService.instance.saveCredentialPassword(password);
      }
      setState(() => _status = _SignInStatus.success);
      HapticFeedback.mediumImpact();
      await Future.delayed(const Duration(milliseconds: 300));
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const MainAppScreen()),
        (_) => false,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _status = _SignInStatus.error;
        _errorMsg = RegistrationRepository.friendlyError(e);
      });
    }
  }

  @override
  void dispose() {
    _livenessVm.removeListener(_onLivenessChanged);
    _livenessVm.dispose();
    _otpController.dispose();
    _phoneInputController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final viewInsets = MediaQuery.viewInsetsOf(context);
    final isLoading = _status == _SignInStatus.loading;

    // Steps: biometric(0) → liveness(1) → [phone(2)?] → otp(3) → password(4)
    // If phone is already known, phone step is skipped → 4 total, else 5
    final hasPhoneStep = _phone.isEmpty;
    final stepCount = hasPhoneStep ? 5 : 4;
    // Map visible step index (skip phone step in count when phone known)
    int stepIndex = _step.index;
    if (!hasPhoneStep && _step.index > _SignInStep.liveness.index) {
      stepIndex = _step.index - 1; // collapse out the phone step
    }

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
          tooltip: 'Back',
          onPressed: () {
            HapticFeedback.selectionClick();
            void goTo(_SignInStep s) => setState(() {
                  _step = s;
                  _status = _SignInStatus.idle;
                  _errorMsg = null;
                });
            switch (_step) {
              case _SignInStep.biometric:
                Navigator.of(context).pop();
              case _SignInStep.liveness:
                goTo(_SignInStep.biometric);
              case _SignInStep.phone:
                goTo(_SignInStep.liveness);
              case _SignInStep.otp:
                goTo(_phone.isNotEmpty ? _SignInStep.liveness : _SignInStep.phone);
              case _SignInStep.password:
                goTo(_SignInStep.otp);
            }
          },
        ),
        title: Text(
          'Sign in',
          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            BrandSpacing.lg,
            BrandSpacing.md,
            BrandSpacing.lg,
            viewInsets.bottom + BrandSpacing.sectionLo,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: MediaQuery.sizeOf(context).height -
                  MediaQuery.paddingOf(context).top -
                  MediaQuery.paddingOf(context).bottom -
                  kToolbarHeight -
                  76, // appBar preferred height
            ),
            child: IntrinsicHeight(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LinearProgressIndicator(
                    value: (stepIndex + 1) / stepCount,
                    minHeight: 4,
                    borderRadius: BorderRadius.circular(2),
                    backgroundColor: scheme.outlineVariant.withValues(alpha: 0.35),
                    color: scheme.secondary,
                  ),
                  SizedBox(height: BrandSpacing.xs),
                  Text(
                    'Step ${stepIndex + 1} of $stepCount',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: BrandSpacing.sectionLo),
                  Expanded(
                    child: _buildStepBody(theme, scheme, isLoading),
                  ),
                  SizedBox(height: BrandSpacing.lg),
                  if (_errorMsg != null) ...[
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: BrandSpacing.md,
                        vertical: BrandSpacing.sm,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.errorContainer.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.error_outline_rounded,
                              size: 18, color: scheme.error),
                          SizedBox(width: BrandSpacing.xs),
                          Expanded(
                            child: Text(
                              _errorMsg!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onErrorContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: BrandSpacing.sm),
                  ],
                  FilledButton(
                  onPressed: isLoading ? null : _primaryAction,
                  style: FilledButton.styleFrom(
                    backgroundColor: scheme.secondary,
                    foregroundColor: scheme.onSecondary,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4 * BrandSpacing.u),
                    ),
                  ),
                  child: isLoading
                      ? SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: scheme.onSecondary,
                          ),
                        )
                      : Text(
                          switch (_step) {
                            _SignInStep.biometric => 'Use Biometrics',
                            _SignInStep.liveness => (_livenessVm.status == LivenessStatus.passed || _livenessVm.status == LivenessStatus.skipped)
                                ? 'Continue'
                                : 'Start Liveness Check',
                            _SignInStep.phone => 'Send OTP',
                            _SignInStep.otp => 'Verify OTP',
                            _SignInStep.password => 'Sign in',
                          },
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: scheme.onSecondary,
                          ),
                        ),
                ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _primaryAction() {
    switch (_step) {
      case _SignInStep.biometric:
        _triggerBiometric();
      case _SignInStep.liveness:
        if (_livenessVm.status == LivenessStatus.passed ||
            _livenessVm.status == LivenessStatus.skipped) {
          // Already passed — advance manually
          _onLivenessChanged();
        } else {
          _openLiveness();
        }
      case _SignInStep.phone:
        _submitPhone();
      case _SignInStep.otp:
        _verifyOtp();
      case _SignInStep.password:
        _signIn();
    }
  }

  void _openLiveness() {
    _livenessVm.reset();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LivenessWebViewPage(
          viewModel: _livenessVm,
          onPassed: () {
            Navigator.of(context).pop();
            // _onLivenessChanged will fire and advance the step
          },
          onFailed: () {
            Navigator.of(context).pop();
          },
        ),
      ),
    );
  }

  Widget _buildStepBody(ThemeData theme, ColorScheme scheme, bool isLoading) {
    switch (_step) {
      case _SignInStep.biometric:
        return _BiometricBody(theme: theme, scheme: scheme, isLoading: isLoading);
      case _SignInStep.liveness:
        return _LivenessBody(
          theme: theme,
          scheme: scheme,
          livenessVm: _livenessVm,
        );
      case _SignInStep.phone:
        return _PhoneInputBody(
          theme: theme,
          scheme: scheme,
          controller: _phoneInputController,
        );
      case _SignInStep.otp:
        return _OtpBody(
          theme: theme,
          scheme: scheme,
          phone: _phone,
          otpSent: _otpSent,
          controller: _otpController,
          onResend: _sendOtp,
        );
      case _SignInStep.password:
        return _PasswordBody(
          theme: theme,
          scheme: scheme,
          controller: _passwordController,
        );
    }
  }
}

// ─── Step bodies ─────────────────────────────────────────────────────────────

class _BiometricBody extends StatelessWidget {
  const _BiometricBody({
    required this.theme,
    required this.scheme,
    required this.isLoading,
  });

  final ThemeData theme;
  final ColorScheme scheme;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: scheme.primaryContainer.withValues(
                alpha: scheme.brightness == Brightness.dark ? 0.35 : 0.55,
              ),
            ),
            child: Padding(
              padding: EdgeInsets.all(BrandSpacing.lg + BrandSpacing.sm),
              child: isLoading
                  ? SizedBox(
                      width: 72,
                      height: 72,
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        color: scheme.onPrimaryContainer,
                      ),
                    )
                  : Icon(
                      Icons.fingerprint_rounded,
                      size: 72,
                      color: scheme.onPrimaryContainer,
                    ),
            ),
          ),
        ),
        SizedBox(height: BrandSpacing.sectionLo),
        Text(
          'Biometric check',
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.35,
          ),
        ),
        SizedBox(height: BrandSpacing.md),
        Text(
          'Verify your identity with fingerprint or face ID to continue signing in.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: scheme.onSurfaceVariant,
            height: 1.5,
          ),
        ),
      ],
    );
  }
}

class _LivenessBody extends StatelessWidget {
  const _LivenessBody({
    required this.theme,
    required this.scheme,
    required this.livenessVm,
  });

  final ThemeData theme;
  final ColorScheme scheme;
  final LivenessViewModel livenessVm;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: livenessVm,
      builder: (context, _) {
        final status = livenessVm.status;
        final isPassed = status == LivenessStatus.passed ||
            status == LivenessStatus.skipped;
        final isFailed = status == LivenessStatus.failed;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isPassed
                      ? scheme.primaryContainer.withValues(alpha: 0.6)
                      : isFailed
                          ? scheme.errorContainer.withValues(alpha: 0.6)
                          : scheme.secondaryContainer.withValues(alpha: 0.55),
                ),
                child: Padding(
                  padding: EdgeInsets.all(BrandSpacing.lg + BrandSpacing.sm),
                  child: Icon(
                    isPassed
                        ? Icons.check_circle_rounded
                        : isFailed
                            ? Icons.cancel_rounded
                            : Icons.face_retouching_natural_rounded,
                    size: 72,
                    color: isPassed
                        ? scheme.primary
                        : isFailed
                            ? scheme.error
                            : scheme.onSecondaryContainer,
                  ),
                ),
              ),
            ),
            SizedBox(height: BrandSpacing.sectionLo),
            Text(
              isPassed
                  ? 'Liveness verified'
                  : isFailed
                      ? 'Liveness failed'
                      : 'Liveness check',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: -0.35,
              ),
            ),
            SizedBox(height: BrandSpacing.md),
            Text(
              isPassed
                  ? 'Your identity has been confirmed. Tap Continue to proceed.'
                  : isFailed
                      ? 'The liveness check did not pass. Tap the button below to retry.'
                      : 'We need to confirm you are a real person. Tap the button below to open the liveness camera.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.5,
              ),
            ),
            if (isPassed && livenessVm.result?.score != null) ...[
              SizedBox(height: BrandSpacing.sm),
              Text(
                'Score: ${livenessVm.result!.score}',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _PhoneInputBody extends StatelessWidget {
  const _PhoneInputBody({
    required this.theme,
    required this.scheme,
    required this.controller,
  });

  final ThemeData theme;
  final ColorScheme scheme;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: scheme.secondaryContainer.withValues(alpha: 0.55),
            ),
            child: Padding(
              padding: EdgeInsets.all(BrandSpacing.lg + BrandSpacing.sm),
              child: Icon(
                Icons.phone_android_rounded,
                size: 56,
                color: scheme.onSecondaryContainer,
              ),
            ),
          ),
        ),
        SizedBox(height: BrandSpacing.sectionLo),
        Text(
          'Enter your phone number',
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.35,
          ),
        ),
        SizedBox(height: BrandSpacing.sm),
        Text(
          'We\'ll send a one-time code to verify it\'s you.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
            height: 1.45,
          ),
        ),
        SizedBox(height: BrandSpacing.lg),
        EthiopiaPhoneField(controller: controller),
      ],
    );
  }
}

class _OtpBody extends StatefulWidget {
  const _OtpBody({
    required this.theme,
    required this.scheme,
    required this.phone,
    required this.otpSent,
    required this.controller,
    required this.onResend,
  });

  final ThemeData theme;
  final ColorScheme scheme;
  final String phone;
  final bool otpSent;
  final TextEditingController controller;
  final VoidCallback onResend;

  @override
  State<_OtpBody> createState() => _OtpBodyState();
}

class _OtpBodyState extends State<_OtpBody> {
  static const _cooldown = 30;
  int _secondsLeft = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startCooldown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _secondsLeft = _cooldown);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) { t.cancel(); return; }
      setState(() {
        _secondsLeft--;
        if (_secondsLeft <= 0) t.cancel();
      });
    });
  }

  void _handleResend() {
    widget.controller.clear();
    widget.onResend();
    _startCooldown();
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final scheme = widget.scheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: scheme.secondaryContainer.withValues(alpha: 0.55),
            ),
            child: Padding(
              padding: EdgeInsets.all(BrandSpacing.lg + BrandSpacing.sm),
              child: Icon(
                Icons.sms_rounded,
                size: 56,
                color: scheme.onSecondaryContainer,
              ),
            ),
          ),
        ),
        SizedBox(height: BrandSpacing.sectionLo),
        Text(
          'Phone verification',
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.35,
          ),
        ),
        SizedBox(height: BrandSpacing.sm),
        Text(
          widget.phone.isNotEmpty
              ? 'Enter the 6-digit code sent to ${widget.phone}'
              : 'Enter the 6-digit code sent to your registered number',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
            height: 1.45,
          ),
        ),
        SizedBox(height: BrandSpacing.lg),
        // ── OTP boxes ──────────────────────────────────────────────────────
        _OtpBoxes(controller: widget.controller, scheme: scheme, theme: theme),
        SizedBox(height: BrandSpacing.md),
        // ── Resend row ─────────────────────────────────────────────────────
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              "Didn't receive a code? ",
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            _secondsLeft > 0
                ? Text(
                    'Resend in ${_secondsLeft}s',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  )
                : GestureDetector(
                    onTap: _handleResend,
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
    );
  }
}

/// 6 individual OTP input boxes backed by a single hidden controller.
class _OtpBoxes extends StatefulWidget {
  const _OtpBoxes({
    required this.controller,
    required this.scheme,
    required this.theme,
  });

  final TextEditingController controller;
  final ColorScheme scheme;
  final ThemeData theme;

  @override
  State<_OtpBoxes> createState() => _OtpBoxesState();
}

class _OtpBoxesState extends State<_OtpBoxes> {
  static const _length = 6;
  final _focusNode = FocusNode();
  final _internalController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _internalController.addListener(_onChanged);
    // Sync external controller changes (e.g. clear on wrong OTP)
    widget.controller.addListener(_onExternalChanged);
  }

  void _onExternalChanged() {
    if (widget.controller.text.isEmpty && _internalController.text.isNotEmpty) {
      _internalController.clear();
    }
  }

  void _onChanged() {
    widget.controller.text = _internalController.text;
    setState(() {});
  }

  @override
  void dispose() {
    _internalController.removeListener(_onChanged);
    widget.controller.removeListener(_onExternalChanged);
    _internalController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final digits = _internalController.text.padRight(_length);
    final scheme = widget.scheme;
    final theme = widget.theme;

    return GestureDetector(
      onTap: () => _focusNode.requestFocus(),
      child: Stack(
        children: [
          // Hidden real input
          Opacity(
            opacity: 0,
            child: TextField(
              controller: _internalController,
              focusNode: _focusNode,
              keyboardType: TextInputType.number,
              maxLength: _length,
              autofocus: true,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(counterText: ''),
            ),
          ),
          // Visible boxes
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(_length, (i) {
              final filled = i < _internalController.text.length;
              final active = i == _internalController.text.length;
              return Container(
                width: 44,
                height: 52,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: filled
                      ? scheme.primaryContainer.withValues(alpha: 0.35)
                      : scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: active
                        ? scheme.primary
                        : filled
                            ? scheme.primary.withValues(alpha: 0.5)
                            : scheme.outlineVariant.withValues(alpha: 0.6),
                    width: active ? 2 : 1,
                  ),
                ),
                alignment: Alignment.center,
                child: filled
                    ? Text(
                        digits[i],
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      )
                    : active
                        ? Container(
                            width: 2,
                            height: 22,
                            decoration: BoxDecoration(
                              color: scheme.primary,
                              borderRadius: BorderRadius.circular(1),
                            ),
                          )
                        : null,
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _PasswordBody extends StatelessWidget {
  const _PasswordBody({
    required this.theme,
    required this.scheme,
    required this.controller,
  });

  final ThemeData theme;
  final ColorScheme scheme;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: scheme.tertiaryContainer.withValues(alpha: 0.55),
            ),
            child: Padding(
              padding: EdgeInsets.all(BrandSpacing.lg + BrandSpacing.sm),
              child: Icon(
                Icons.lock_rounded,
                size: 56,
                color: scheme.onTertiaryContainer,
              ),
            ),
          ),
        ),
        SizedBox(height: BrandSpacing.sectionLo),
        Text(
          'Enter your password',
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.35,
          ),
        ),
        SizedBox(height: BrandSpacing.sm),
        Text(
          'Last step — enter your Ahadu account password to sign in.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
            height: 1.45,
          ),
        ),
        SizedBox(height: BrandSpacing.lg),
        PasswordField(controller: controller, labelText: 'Password', showRules: false),
      ],
    );
  }
}
