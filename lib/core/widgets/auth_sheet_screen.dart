import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../design_system/lavendays.dart';
import 'lavendays_widgets.dart' show LavendaysClockTile;

class AuthSheetScreen extends StatelessWidget {
  const AuthSheetScreen({
    super.key,
    required this.title,
    required this.description,
    required this.onBack,
    required this.child,
  });

  final String title;
  final String description;
  final VoidCallback onBack;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final headerHeight =
        Lavendays.authHeaderHeight + MediaQuery.paddingOf(context).top;
    return Scaffold(
      backgroundColor: Lavendays.canvas,
      body: LayoutBuilder(
        builder: (context, viewport) => CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverToBoxAdapter(
              child: SizedBox(
                height: headerHeight,
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Lavendays.space5,
                      Lavendays.space5,
                      Lavendays.space5,
                      Lavendays.space8,
                    ),
                    child: Stack(
                      children: [
                        Align(
                          alignment: Alignment.topLeft,
                          child: IconButton.filled(
                            onPressed: onBack,
                            tooltip: MaterialLocalizations.of(
                              context,
                            ).backButtonTooltip,
                            style: IconButton.styleFrom(
                              minimumSize: const Size.square(48),
                              backgroundColor: Lavendays.surface,
                              foregroundColor: Lavendays.action,
                              shape: const RoundedRectangleBorder(
                                borderRadius: BorderRadius.all(
                                  Radius.circular(Lavendays.radiusMd),
                                ),
                              ),
                            ),
                            icon: const Icon(Icons.arrow_back_rounded),
                          ),
                        ),
                        const Align(
                          alignment: Alignment.bottomCenter,
                          child: Padding(
                            padding: EdgeInsets.only(bottom: Lavendays.space1),
                            child: LavendaysClockTile(
                              size: Lavendays.authClockTileSize,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: reduceMotion ? 0 : 1, end: 0),
                duration: reduceMotion
                    ? Duration.zero
                    : Lavendays.authSheetEntrance,
                curve: Curves.easeOutCubic,
                builder: (context, progress, child) => Transform.translate(
                  offset: Offset(0, viewport.maxHeight * progress),
                  child: child,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: math.max(0.0, viewport.maxHeight - headerHeight),
                  ),
                  child: Material(
                    color: Lavendays.surface,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(Lavendays.radiusXl),
                    ),
                    child: SafeArea(
                      top: false,
                      minimum: const EdgeInsets.only(bottom: Lavendays.space6),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          Lavendays.space5,
                          Lavendays.space5,
                          Lavendays.space5,
                          0,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Semantics(
                              header: true,
                              child: Text(title, style: Lavendays.headline),
                            ),
                            const SizedBox(height: Lavendays.space2),
                            Text(
                              description,
                              style: Lavendays.body.copyWith(
                                color: Lavendays.secondary,
                              ),
                            ),
                            const SizedBox(height: Lavendays.space6),
                            child,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AuthTextField extends StatelessWidget {
  const AuthTextField({
    super.key,
    required this.label,
    required this.icon,
    required this.controller,
    required this.validator,
    this.keyboardType,
    this.autofillHints,
    this.textInputAction,
    this.onSubmitted,
    this.passwordHidden,
    this.onTogglePassword,
  });

  final String label;
  final IconData icon;
  final TextEditingController controller;
  final FormFieldValidator<String> validator;
  final TextInputType? keyboardType;
  final Iterable<String>? autofillHints;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final bool? passwordHidden;
  final VoidCallback? onTogglePassword;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      autofillHints: autofillHints,
      textInputAction: textInputAction,
      onFieldSubmitted: onSubmitted,
      obscureText: passwordHidden ?? false,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      style: Lavendays.body,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: Lavendays.body.copyWith(color: Lavendays.secondary),
        floatingLabelBehavior: FloatingLabelBehavior.auto,
        prefixIcon: Icon(icon, color: Lavendays.secondary, size: 20),
        suffixIcon: onTogglePassword == null
            ? null
            : IconButton(
                onPressed: onTogglePassword,
                tooltip: passwordHidden == true
                    ? 'Show password'
                    : 'Hide password',
                icon: Icon(
                  passwordHidden == true
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: Lavendays.secondary,
                  size: 20,
                ),
              ),
      ),
    );
  }
}

class AuthConsentCheckbox extends StatelessWidget {
  const AuthConsentCheckbox({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool?>? onChanged;

  @override
  Widget build(BuildContext context) => CheckboxListTile(
    value: value,
    onChanged: onChanged,
    title: Text(label, style: Lavendays.body),
    controlAffinity: ListTileControlAffinity.leading,
    contentPadding: EdgeInsets.zero,
    side: const BorderSide(color: Lavendays.outline, width: 2),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(Lavendays.radiusMd)),
    ),
    checkboxShape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(Lavendays.radiusSm)),
    ),
  );
}
