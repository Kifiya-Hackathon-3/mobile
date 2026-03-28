import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../theme/brand_spacing.dart';

class EthiopiaPhoneField extends StatefulWidget {
  const EthiopiaPhoneField({
    super.key,
    required this.controller,
    this.onChanged,
    this.enabled = true,
  });

  final TextEditingController controller;
  final ValueChanged<String>? onChanged;
  final bool enabled;

  static bool isValid(String phone) => _normalize(phone) != null;

  static String normalize(String phone) => _normalize(phone) ?? phone;

  static String? _normalize(String phone) {
    final cleaned = phone.replaceAll(RegExp(r'[\s\-()]'), '');
    if (RegExp(r'^\+251[79]\d{8}$').hasMatch(cleaned)) return cleaned;
    if (RegExp(r'^251[79]\d{8}$').hasMatch(cleaned)) return '+$cleaned';
    if (RegExp(r'^0[79]\d{8}$').hasMatch(cleaned)) return '+251${cleaned.substring(1)}';
    return null;
  }

  @override
  State<EthiopiaPhoneField> createState() => _EthiopiaPhoneFieldState();
}

class _EthiopiaPhoneFieldState extends State<EthiopiaPhoneField> {
  String _value = '';

  @override
  void initState() {
    super.initState();
    _value = widget.controller.text;
    widget.controller.addListener(_onControllerChanged);
  }

  void _onControllerChanged() {
    final text = widget.controller.text;
    if (text != _value) {
      setState(() => _value = text);
      widget.onChanged?.call(text);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    super.dispose();
  }

  bool get _hasInput => _value.isNotEmpty;
  bool get _valid => EthiopiaPhoneField.isValid(_value);

  String? get _errorText {
    // Only show error once user has typed enough to form a real attempt
    final cleaned = _value.replaceAll(RegExp(r'[\s\-()]'), '');
    if (_hasInput && cleaned.length >= 5 && !_valid) {
      return 'Enter a valid Ethiopian number (e.g. 0912 345 678)';
    }
    return null;
  }

  String? get _helperText {
    if (!_hasInput) return '+251 or 0 prefix · 9 digits';
    if (_valid) {
      // Show formatted number
      final normalized = EthiopiaPhoneField._normalize(_value)!;
      final digits = normalized.substring(4);
      if (digits.length == 9) {
        return '+251 ${digits.substring(0, 2)} ${digits.substring(2, 5)} ${digits.substring(5)}';
      }
    }
    return '+251 or 0 prefix · 9 digits';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return TextFormField(
      controller: widget.controller,
      enabled: widget.enabled,
      keyboardType: TextInputType.phone,
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'[0-9+\s\-()]')),
      ],
      decoration: InputDecoration(
        labelText: 'Phone number',
        hintText: '09XX XXX XXXX',
        prefixIcon: Padding(
          padding: const EdgeInsets.symmetric(horizontal: BrandSpacing.sm),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('🇪🇹', style: TextStyle(fontSize: 20)),
              const SizedBox(width: 4),
              Text(
                '+251',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
        errorText: _errorText,
        helperText: _helperText,
        helperStyle: theme.textTheme.bodySmall?.copyWith(
          color: _valid ? Colors.green.shade600 : scheme.onSurfaceVariant,
          fontWeight: _valid ? FontWeight.w600 : FontWeight.normal,
        ),
        suffixIcon: _hasInput
            ? Icon(
                _valid ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                color: _valid ? Colors.green.shade600 : scheme.onSurfaceVariant.withValues(alpha: 0.4),
                size: 20,
              )
            : null,
        filled: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4 * BrandSpacing.u),
        ),
      ),
    );
  }
}
