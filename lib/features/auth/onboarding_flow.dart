import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../main/main_app_screen.dart';
import '../../theme/brand_spacing.dart';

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

  final _passwordKey = GlobalKey<FormState>();
  final _phoneKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();

  int _index = 0;

  @override
  void dispose() {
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
      _OnboardingStepKind.biometrics => 'Submit biometrics',
      _OnboardingStepKind.liveness => 'Submit liveness check',
      _OnboardingStepKind.password => 'Submit password',
      _OnboardingStepKind.phone => 'Verify phone',
      _OnboardingStepKind.complete => 'Enter Ahadu',
    };
  }

  void _primaryPressed() {
    if (_kind == _OnboardingStepKind.password) {
      if (!(_passwordKey.currentState?.validate() ?? false)) {
        HapticFeedback.selectionClick();
        return;
      }
    }
    if (_kind == _OnboardingStepKind.phone) {
      if (!(_phoneKey.currentState?.validate() ?? false)) {
        HapticFeedback.selectionClick();
        return;
      }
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
      setState(() => _index--);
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
              key: _phoneKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    key: const ValueKey('onboarding_phone'),
                    controller: _phoneController,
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
                  SizedBox(height: BrandSpacing.md),
                  TextFormField(
                    key: const ValueKey('onboarding_otp'),
                    controller: _otpController,
                    keyboardType: TextInputType.number,
                    autocorrect: false,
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
              ),
            ),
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
    final viewInsets = MediaQuery.viewInsetsOf(context);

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
      body: AnimatedPadding(
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        padding: EdgeInsets.only(bottom: viewInsets.bottom),
        child: SafeArea(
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
                  onPressed: _primaryPressed,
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
      ),
    );
  }
}
