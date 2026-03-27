import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../main/main_app_screen.dart';
import '../../theme/brand_spacing.dart';

/// Sign-in flow: biometric → password → security token (3FA), then main app.
class SignInFlow extends StatefulWidget {
  const SignInFlow({super.key});

  @override
  State<SignInFlow> createState() => _SignInFlowState();
}

class _SignInFlowState extends State<SignInFlow> {
  static const _stepCount = 3;

  int _step = 0;
  final _passwordController = TextEditingController();
  final _tokenController = TextEditingController();

  @override
  void dispose() {
    _passwordController.dispose();
    _tokenController.dispose();
    super.dispose();
  }

  void _goToMain() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const MainAppScreen()),
      (_) => false,
    );
  }

  void _primaryAction() {
    HapticFeedback.lightImpact();
    if (_step < _stepCount - 1) {
      setState(() => _step++);
    } else {
      _goToMain();
    }
  }

  void _back() {
    HapticFeedback.selectionClick();
    if (_step > 0) {
      setState(() => _step--);
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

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
          'Sign in',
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
                LinearProgressIndicator(
                value: (_step + 1) / _stepCount,
                minHeight: 4,
                borderRadius: BorderRadius.circular(2),
                backgroundColor: scheme.outlineVariant.withValues(alpha: 0.35),
                color: scheme.secondary,
              ),
              SizedBox(height: BrandSpacing.xs),
              Text(
                'Step ${_step + 1} of $_stepCount',
                textAlign: TextAlign.center,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: BrandSpacing.sectionLo),
              Expanded(
                child: SingleChildScrollView(
                  child: _StepBody(
                    step: _step,
                    scheme: scheme,
                    theme: theme,
                    passwordController: _passwordController,
                    tokenController: _tokenController,
                  ),
                ),
              ),
              SizedBox(height: BrandSpacing.lg),
              FilledButton(
                onPressed: _primaryAction,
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
                    _step == 0
                        ? 'Authenticate with biometrics'
                        : _step == 1
                            ? 'Continue'
                            : 'Sign in',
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

class _StepBody extends StatelessWidget {
  const _StepBody({
    required this.step,
    required this.scheme,
    required this.theme,
    required this.passwordController,
    required this.tokenController,
  });

  final int step;
  final ColorScheme scheme;
  final ThemeData theme;
  final TextEditingController passwordController;
  final TextEditingController tokenController;

  @override
  Widget build(BuildContext context) {
    switch (step) {
      case 0:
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
                  child: Icon(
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
              'Confirm it is you with your fingerprint, face, or device PIN. '
              'This replaces typing your password when your device supports it.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.5,
              ),
            ),
          ],
        );
      case 1:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Account password',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: -0.35,
              ),
            ),
            SizedBox(height: BrandSpacing.sm),
            Text(
              'Enter the password for your Ahadu account.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.45,
              ),
            ),
            SizedBox(height: BrandSpacing.lg),
            TextField(
              controller: passwordController,
              obscureText: true,
              autocorrect: false,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                labelText: 'Password',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(4 * BrandSpacing.u),
                ),
                filled: true,
              ),
            ),
          ],
        );
      default:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Security token',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: -0.35,
              ),
            ),
            SizedBox(height: BrandSpacing.sm),
            Text(
              'Third factor: enter the one-time code from your authenticator app '
              'or hardware token to finish signing in.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.45,
              ),
            ),
            SizedBox(height: BrandSpacing.lg),
            TextField(
              controller: tokenController,
              keyboardType: TextInputType.number,
              autocorrect: false,
              maxLength: 8,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                labelText: 'Token code',
                hintText: 'e.g. 123 456',
                counterText: '',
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
}
