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

class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _acceptedTerms = false;
  bool _passwordHidden = true;
  bool _creatingAccount = false;

  bool get _canCreateAccount =>
      !_creatingAccount &&
      _acceptedTerms &&
      _nameController.text.trim().isNotEmpty &&
      _emailController.text.trim().isNotEmpty &&
      _passwordController.text.isNotEmpty;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _createAccount() async {
    if (!_canCreateAccount || !_formKey.currentState!.validate()) return;
    setState(() => _creatingAccount = true);

    try {
      await ref
          .read(authRepositoryProvider)
          .signUp(
            name: _nameController.text,
            email: _emailController.text,
            password: _passwordController.text,
          );
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      showLavendaysErrorToast(context, _firebaseAuthErrorMessage(error));
    } catch (_) {
      if (!mounted) return;
      showLavendaysErrorToast(
        context,
        'We could not create your account. Please try again.',
      );
    } finally {
      if (mounted) setState(() => _creatingAccount = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthSheetScreen(
      title: 'Create your account',
      description: 'Turn assignments and notes into a plan you can follow.',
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
                label: 'Full name',
                icon: Icons.person_outline_rounded,
                controller: _nameController,
                validator: _validateName,
                keyboardType: TextInputType.name,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.name],
              ),
              const SizedBox(height: Lavendays.space4),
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
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.newPassword],
                passwordHidden: _passwordHidden,
                onTogglePassword: () =>
                    setState(() => _passwordHidden = !_passwordHidden),
              ),
              const SizedBox(height: Lavendays.space4),
              AuthConsentCheckbox(
                label:
                    'I agree to Cadence’s Terms of Service and Privacy Policy.',
                value: _acceptedTerms,
                onChanged: _creatingAccount
                    ? null
                    : (value) =>
                          setState(() => _acceptedTerms = value ?? false),
              ),
              const SizedBox(height: Lavendays.space6),
              Button(
                label: 'Create Account',
                onPressed: _canCreateAccount ? _createAccount : null,
                loading: _creatingAccount,
              ),
              const SizedBox(height: Lavendays.space6),
              AuthAlternativeActions(
                switchLabel: 'Already have an account? Sign in',
                onSwitch: () => context.pushReplacementNamed(AppRoutes.signIn),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _firebaseAuthErrorMessage(FirebaseAuthException error) =>
    switch (error.code) {
      'email-already-in-use' =>
        'An account already exists with this email address.',
      'invalid-email' => 'Please enter a valid email address.',
      'weak-password' => 'Please choose a stronger password.',
      'network-request-failed' =>
        'Check your internet connection and try again.',
      _ => 'We could not create your account. Please try again.',
    };

String? _validateName(String? value) =>
    value == null || value.trim().isEmpty ? 'Please enter your name.' : null;

String? _validatePassword(String? value) =>
    value == null || value.length < 8 ? 'Use at least 8 characters.' : null;
