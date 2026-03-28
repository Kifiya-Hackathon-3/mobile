import 'package:flutter/material.dart';

import '../../../theme/brand_spacing.dart';

class _Rule {
  const _Rule({required this.label, required this.test});
  final String label;
  final bool Function(String) test;
}

const List<_Rule> _rules = [
  _Rule(label: 'At least 8 characters', test: _minLength),
  _Rule(label: 'At least one uppercase letter', test: _hasUpper),
  _Rule(label: 'At least one lowercase letter', test: _hasLower),
  _Rule(label: 'At least one number', test: _hasDigit),
  _Rule(label: 'At least one special character (!@#\$%^&*…)', test: _hasSpecial),
];

bool _minLength(String p) => p.length >= 8;
bool _hasUpper(String p) => p.contains(RegExp(r'[A-Z]'));
bool _hasLower(String p) => p.contains(RegExp(r'[a-z]'));
bool _hasDigit(String p) => p.contains(RegExp(r'[0-9]'));
bool _hasSpecial(String p) => p.contains(RegExp(r"""[!@#$%^&*(),.?":{}|<>\-_=+\[\]\\;'`~/]"""));

class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    this.labelText = 'Password',
    this.onChanged,
    this.showRules = true,
  });

  final TextEditingController controller;
  final String labelText;
  final ValueChanged<String>? onChanged;
  /// Whether to show the live validation rules below the field.
  /// Pass false for sign-in where the user enters an existing password.
  final bool showRules;

  static bool isValid(String password) => _rules.every((r) => r.test(password));

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _obscure = true;
  String _value = '';

  @override
  void initState() {
    super.initState();
    _value = widget.controller.text;
    widget.controller.addListener(_onControllerChanged);
  }

  void _onControllerChanged() {
    if (mounted && widget.controller.text != _value) {
      setState(() => _value = widget.controller.text);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: widget.controller,
          obscureText: _obscure,
          decoration: InputDecoration(
            labelText: widget.labelText,
            suffixIcon: IconButton(
              icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
              onPressed: () => setState(() => _obscure = !_obscure),
            ),
          ),
          onChanged: (v) {
            setState(() => _value = v);
            widget.onChanged?.call(v);
          },
        ),
        if (widget.showRules) SizedBox(height: BrandSpacing.xs),
        if (widget.showRules) for (final rule in _rules)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  Icon(
                    rule.test(_value) ? Icons.check_circle_rounded : (_value.isEmpty ? Icons.circle_outlined : Icons.cancel_rounded),
                    size: 16,
                    color: rule.test(_value) ? Colors.green.shade600 : (_value.isEmpty ? scheme.onSurfaceVariant.withValues(alpha: 0.45) : scheme.error),
                  ),
                  SizedBox(width: BrandSpacing.xs),
                  Text(
                    rule.label,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: rule.test(_value)
                          ? Colors.green.shade600
                          : _value.isEmpty
                              ? scheme.onSurfaceVariant.withValues(alpha: 0.55)
                              : scheme.error,
                    ),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}
