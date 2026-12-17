import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/app_router.dart';
import '../../../../core/design_system/lavendays.dart';
import '../../../../core/widgets/auth_sheet_screen.dart';
import '../../../../core/widgets/lavendays_error_toast.dart';
import '../../../../core/widgets/lavendays_widgets.dart';
import '../../providers/auth_providers.dart';
import '../widgets/auth_alternative_actions.dart';

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _passwordHidden = true;
  bool _signingIn = false;
  bool _sendingReset = false;

  bool get _canSignIn =>
      !_signingIn &&
      !_sendingReset &&
      _emailController.text.trim().isNotEmpty &&
      _passwordController.text.isNotEmpty;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (!_canSignIn || !_formKey.currentState!.validate()) return;
    setState(() => _signingIn = true);

    try {
      await ref
          .read(authRepositoryProvider)
          .signIn(
            email: _emailController.text,
            password: _passwordController.text,
          );
    } on FirebaseAuthException catch (error) {
      if (mounted)
        showLavendaysErrorToast(context, _firebaseSignInErrorMessage(error));
    } catch (_) {
      if (mounted)
        showLavendaysErrorToast(
          context,
          'We could not sign you in. Please try again.',
        );
    } finally {
      if (mounted) setState(() => _signingIn = false);
    }
  }

  Future<void> _resetPassword() async {
    final email = _emailController.text.trim();
    if (validateAuthEmail(email) != null) {
      showLavendaysErrorToast(
        context,
        'Enter your email to reset your password.',
      );
      return;
    }
    setState(() => _sendingReset = true);
    const confirmation =
        'If an account exists for this email, you’ll receive a reset link.';
    try {
      await ref.read(authRepositoryProvider).sendPasswordResetEmail(email);
      _showMessage(confirmation);
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      if (error.code == 'user-not-found') {
        _showMessage(confirmation);
      } else {
        showLavendaysErrorToast(
          context,
          'We could not send a reset link. Please try again.',
        );
      }
    } catch (_) {
      if (mounted)
        showLavendaysErrorToast(
          context,
          'We could not send a reset link. Please try again.',
        );
    } finally {
      if (mounted) setState(() => _sendingReset = false);
    }
  }

  void _showMessage(String message) {
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthSheetScreen(
      title: 'Welcome back',
      description: 'Sign in to pick up where you left off.',
      onBack: () =>
          context.canPop() ? context.pop() : context.goNamed(AppRoutes.welcome),
      child: AutofillGroup(
        child: Form(
          key: _formKey,
          onChanged: () => setState(() {}),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AuthTextField(
                label: 'Email',
                icon: Icons.mail_outline_rounded,
                controller: _emailController,
                validator: validateAuthEmail,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
              ),
              const SizedBox(height: Lavendays.space4),
              AuthTextField(
                label: 'Password',
                icon: Icons.lock_outline_rounded,
                controller: _passwordController,
                validator: _validatePassword,
                autofillHints: const [AutofillHints.password],
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _signIn(),
                passwordHidden: _passwordHidden,
                onTogglePassword: () =>
                    setState(() => _passwordHidden = !_passwordHidden),
              ),
              const SizedBox(height: Lavendays.space1),
              Align(
                alignment: Alignment.centerRight,
                child: Button(
                  label: 'Forgot password?',
                  variant: ButtonVariant.text,
                  onPressed: _signingIn || _sendingReset
                      ? null
                      : _resetPassword,
                ),
              ),
              const SizedBox(height: Lavendays.space3),
              Button(
                label: 'Sign In',
                onPressed: _canSignIn ? _signIn : null,
                loading: _signingIn,
              ),
              const SizedBox(height: Lavendays.space6),
              AuthAlternativeActions(
                switchLabel: 'New to Cadence? Create an account',
                onSwitch: () => context.pushReplacementNamed(AppRoutes.signUp),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _firebaseSignInErrorMessage(
  FirebaseAuthException error,
) => switch (error.code) {
  'user-not-found' || 'wrong-password' || 'invalid-credential' =>
    'We could not find an account with those details. Create an account to get started.',
  'invalid-email' => 'Please enter a valid email address.',
  'network-request-failed' => 'Check your internet connection and try again.',
  _ => 'We could not sign you in. Please try again.',
};

String? _validatePassword(String? value) =>
    value == null || value.isEmpty ? 'Please enter your password.' : null;
