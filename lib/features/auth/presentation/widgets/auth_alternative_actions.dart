import 'package:flutter/material.dart';

import '../../../../core/design_system/lavendays.dart';
import '../../../../core/widgets/lavendays_error_toast.dart';
import '../../../../core/widgets/lavendays_widgets.dart';

class AuthAlternativeActions extends StatelessWidget {
  const AuthAlternativeActions({
    super.key,
    required this.switchLabel,
    required this.onSwitch,
  });

  final String switchLabel;
  final VoidCallback onSwitch;

  void _showUnavailable(BuildContext context, String provider) {
    showLavendaysErrorToast(
      context,
      '$provider sign-in is currently unavailable.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(child: Divider()),
            Flexible(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Lavendays.space3,
                ),
                child: Text(
                  'Or continue with',
                  style: Lavendays.label,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            const Expanded(child: Divider()),
          ],
        ),
        const SizedBox(height: Lavendays.space3),
        Button(
          label: 'Google',
          icon: Icons.g_mobiledata_rounded,
          variant: ButtonVariant.secondary,
          onPressed: () => _showUnavailable(context, 'Google'),
        ),
        const SizedBox(height: Lavendays.space2),
        Button(
          label: 'Apple',
          icon: Icons.apple,
          variant: ButtonVariant.secondary,
          onPressed: () => _showUnavailable(context, 'Apple'),
        ),
        const SizedBox(height: Lavendays.space3),
        Center(
          child: Button(
            label: switchLabel,
            variant: ButtonVariant.text,
            onPressed: onSwitch,
          ),
        ),
      ],
    );
  }
}

String? validateAuthEmail(String? value) {
  final email = value?.trim() ?? '';
  if (email.isEmpty) return 'Please enter your email.';
  if (!email.contains('@')) return 'Please enter a valid email.';
  return null;
}
