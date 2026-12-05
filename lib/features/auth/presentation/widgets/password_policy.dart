import 'package:flutter/material.dart';
import 'package:mm/features/auth/presentation/widgets/auth_widgets.dart';

/// Single source of truth for password rules.
class PasswordPolicy {
  static const minLength = 8;

  static const _common = {
    'password1',
    'password123',
    'qwerty123',
    'qwertyui',
    'welcome1',
    'welcome123',
    'admin123',
    'letmein1',
    'iloveyou',
    '12345678',
    '123456789',
  };

  static bool hasMinLength(String v) => v.length >= minLength;
  static bool hasLower(String v) => RegExp(r'[a-z]').hasMatch(v);
  static bool hasUpper(String v) => RegExp(r'[A-Z]').hasMatch(v);
  static bool hasDigit(String v) => RegExp(r'\d').hasMatch(v);
  static bool isCommon(String v) => _common.contains(v.toLowerCase());

  /// Returns an error message, or null if the password is acceptable.
  static String? validate(String? v) {
    if (v == null || v.isEmpty) return 'Please enter a password';
    if (!hasMinLength(v)) return 'At least $minLength characters';
    if (!hasLower(v)) return 'Add a lowercase letter';
    if (!hasUpper(v)) return 'Add an uppercase letter';
    if (!hasDigit(v)) return 'Add a number';
    if (isCommon(v)) return 'This password is too common';
    return null;
  }
}

/// Live checklist shown under the password field.
class PasswordRequirements extends StatelessWidget {
  final TextEditingController controller;
  const PasswordRequirements({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final v = value.text;
        return SizedBox(
          width: double.infinity,
          child: Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _row('At least ${PasswordPolicy.minLength} characters',
                    PasswordPolicy.hasMinLength(v)),
                _row('Lowercase letter (a-z)', PasswordPolicy.hasLower(v)),
                _row('Uppercase letter (A-Z)', PasswordPolicy.hasUpper(v)),
                _row('A number (0-9)', PasswordPolicy.hasDigit(v)),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _row(String text, bool ok) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Icon(
            ok ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
            size: 16,
            color: ok ? const Color(0xFF2E9E6B) : AuthColors.muted,
          ),
          const SizedBox(width: 8),
          Text(
            text,
            style: TextStyle(
              fontSize: 12.5,
              color: ok ? AuthColors.ink : AuthColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}