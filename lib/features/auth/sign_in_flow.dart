import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

import '../main/main_app_screen.dart';
import '../../core/network/wallet_api_client.dart';
import '../../core/services/user_storage_service.dart';
import '../../theme/brand_spacing.dart';
import 'repository/otp_repository.dart';

/// Sign-in flow: biometric → OTP → password → POST /v1/auth/sso
class SignInFlow extends StatefulWidget {
  const SignInFlow({super.key});

  @override
  State<SignInFlow> createState() => _SignInFlowState();
}

enum _SignInStep { biometric, phone, otp, password }

enum _SignInStatus { idle, loading, error, success }

class _SignInFlowState extends State<SignInFlow> {
  _SignInStep _step = _SignInStep.biometric;
  _SignInStatus _status = _SignInStatus.idle;
  String? _errorMsg;

  // Biometric
  final _localAuth = LocalAuthentication();
  // ignore: unused_field
  bool _biometricDone = false;

  // OTP
  final _otpController = TextEditingController();
  final _phoneInputController = TextEditingController();
  String _phone = '';
  bool _otpSent = false;

  // Password
  final _passwordController = TextEditingController();
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    _loadPhone();
    WidgetsBinding.instance.addPostFrameCallback((_) => _triggerBiometric());
  }

  Future<void> _loadPhone() async {
    final phone = await UserStorageService.instance.loadRegisteredPhone();
    if (mounted) {
      setState(() => _phone = phone ?? '');
      _phoneInputController.text = phone ?? '';
    }
  }

  void _afterBiometric() {
    // If we already have a phone, send OTP immediately
    if (_phone.isNotEmpty) {
      setState(() {
        _biometricDone = true;
        _status = _SignInStatus.idle;
        _step = _SignInStep.otp;
      });
      _sendOtp();
    } else {
      // No stored phone — ask for it
      setState(() {
        _biometricDone = true;
        _status = _SignInStatus.idle;
        _step = _SignInStep.phone;
      });
    }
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
    } catch (e) {
      if (!mounted) return;
      // Pigeon channel error = no hardware — skip
      final msg = e.toString();
      if (msg.contains('pigeon') || msg.contains('channel') || msg.contains('PlatformException')) {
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
    final phone = _phoneInputController.text.trim();
    if (phone.isEmpty) {
      setState(() => _errorMsg = 'Enter your phone number.');
      return;
    }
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
        setState(() {
          _status = _SignInStatus.error;
          _errorMsg = 'Incorrect OTP. Try again.';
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
        '/v1/auth/sso',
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
        }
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
      final msg = e.toString();
      String friendly;
      if (msg.contains('401')) {
        friendly = 'Incorrect password.';
      } else if (msg.contains('404')) {
        friendly = 'Account not found.';
      } else if (msg.contains('SocketException') || msg.contains('Connection')) {
        friendly = 'Could not reach the server.';
      } else {
        friendly = 'Sign-in failed. Try again.';
      }
      setState(() {
        _status = _SignInStatus.error;
        _errorMsg = friendly;
      });
    }
  }

  @override
  void dispose() {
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

    // If phone step is skipped (phone already known), treat as 3 steps
    final hasPhoneStep = _step == _SignInStep.phone ||
        (_phone.isEmpty && _step.index <= _SignInStep.phone.index);
    final stepCount = hasPhoneStep ? 4 : 3;
    final stepIndex = hasPhoneStep ? _step.index : (_step.index > 0 ? _step.index - 1 : 0);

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
            if (_step == _SignInStep.phone) {
              setState(() {
                _step = _SignInStep.biometric;
                _status = _SignInStatus.idle;
                _errorMsg = null;
              });
            } else if (_step == _SignInStep.otp) {
              setState(() {
                _step = _phone.isNotEmpty && _phoneInputController.text.isEmpty
                    ? _SignInStep.biometric
                    : _SignInStep.phone;
                _status = _SignInStatus.idle;
                _errorMsg = null;
              });
            } else if (_step == _SignInStep.password) {
              setState(() {
                _step = _SignInStep.otp;
                _status = _SignInStatus.idle;
                _errorMsg = null;
              });
            } else {
              Navigator.of(context).pop();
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
                          _step == _SignInStep.biometric
                              ? 'Use Biometrics'
                              : _step == _SignInStep.phone
                                  ? 'Send OTP'
                                  : _step == _SignInStep.otp
                                      ? 'Verify OTP'
                                      : 'Sign in',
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
    if (_step == _SignInStep.biometric) {
      _triggerBiometric();
    } else if (_step == _SignInStep.phone) {
      _submitPhone();
    } else if (_step == _SignInStep.otp) {
      _verifyOtp();
    } else {
      _signIn();
    }
  }

  Widget _buildStepBody(ThemeData theme, ColorScheme scheme, bool isLoading) {
    switch (_step) {
      case _SignInStep.biometric:
        return _BiometricBody(theme: theme, scheme: scheme, isLoading: isLoading);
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
          obscure: _obscure,
          onToggleObscure: () => setState(() => _obscure = !_obscure),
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
        TextField(
          controller: controller,
          keyboardType: TextInputType.phone,
          autofocus: true,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            labelText: 'Phone number',
            hintText: '+251 9XX XXX XXX',
            prefixIcon: const Icon(Icons.phone_rounded),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(4 * BrandSpacing.u),
            ),
            filled: true,
          ),
        ),
      ],
    );
  }
}

class _OtpBody extends StatelessWidget {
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
          phone.isNotEmpty
              ? 'Enter the OTP sent to $phone'
              : 'Enter the OTP sent to your registered number',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
            height: 1.45,
          ),
        ),
        SizedBox(height: BrandSpacing.lg),
        TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          autofocus: true,
          maxLength: 8,
          textInputAction: TextInputAction.done,
          style: theme.textTheme.headlineMedium?.copyWith(
            letterSpacing: 6,
            fontWeight: FontWeight.w700,
          ),
          decoration: InputDecoration(
            hintText: '• • • • • •',
            counterText: '',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(4 * BrandSpacing.u),
            ),
            filled: true,
          ),
        ),
        SizedBox(height: BrandSpacing.sm),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: onResend,
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text('Resend OTP'),
            style: TextButton.styleFrom(
              foregroundColor: scheme.secondary,
              textStyle: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PasswordBody extends StatelessWidget {
  const _PasswordBody({
    required this.theme,
    required this.scheme,
    required this.controller,
    required this.obscure,
    required this.onToggleObscure,
  });

  final ThemeData theme;
  final ColorScheme scheme;
  final TextEditingController controller;
  final bool obscure;
  final VoidCallback onToggleObscure;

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
        TextField(
          controller: controller,
          obscureText: obscure,
          autocorrect: false,
          autofocus: true,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            labelText: 'Password',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(4 * BrandSpacing.u),
            ),
            filled: true,
            suffixIcon: IconButton(
              icon: Icon(obscure
                  ? Icons.visibility_off_rounded
                  : Icons.visibility_rounded),
              tooltip: obscure ? 'Show password' : 'Hide password',
              onPressed: onToggleObscure,
            ),
          ),
        ),
      ],
    );
  }
}
