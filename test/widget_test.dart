// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:cadence_project/core/design_system/lavendays.dart';
import 'package:cadence_project/features/auth/providers/auth_providers.dart';
import 'package:cadence_project/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:cadence_project/features/auth/presentation/screens/sign_up_screen.dart';
import 'package:cadence_project/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Welcome screen shows the Lavendays introduction', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(393, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => Stream.value(null)),
        ],
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Lavendays'), findsOneWidget);
    expect(find.text('Your day, in full bloom'), findsOneWidget);
    final createAccount = find.widgetWithText(
      FilledButton,
      'Create an account',
    );
    final logIn = find.widgetWithText(OutlinedButton, 'Log in');
    expect(createAccount, findsOneWidget);
    expect(logIn, findsOneWidget);

    await tester.tap(createAccount);
    await _expectSheetEntersFromBelow(tester, 'Create your account');
    expect(find.byType(SignUpScreen), findsOneWidget);

    final create = find.widgetWithText(FilledButton, 'Create Account');
    expect(tester.widget<FilledButton>(create).onPressed, isNull);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Full name'),
      'Ava Chen',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'ava@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'password123',
    );
    await tester.pump();
    expect(tester.widget<FilledButton>(create).onPressed, isNull);
    final terms = find.byType(CheckboxListTile);
    await tester.ensureVisible(terms);
    await tester.pumpAndSettle();
    await tester.tap(terms);
    await tester.pump();
    expect(tester.widget<FilledButton>(create).onPressed, isNotNull);

    final signUpGoogle = find.widgetWithText(OutlinedButton, 'Google');
    await tester.ensureVisible(signUpGoogle);
    await tester.pumpAndSettle();
    await tester.tap(signUpGoogle);
    await _expectTopError(tester, 'Google sign-in is currently unavailable.');

    // Close the keyboard before sending the system back action.
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(logIn);
    await _expectSheetEntersFromBelow(tester, 'Welcome back');
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(find.text('Forgot password?'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Google'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Apple'), findsOneWidget);

    await tester.tap(find.text('Forgot password?'));
    const resetError = 'Enter your email to reset your password.';
    await _expectTopError(tester, resetError);
    await tester.pump(const Duration(seconds: 5));
    expect(find.text(resetError), findsNothing);
  });
}

Future<void> _expectTopError(WidgetTester tester, String message) async {
  await tester.pump();
  final toast = find.text(message);
  expect(toast, findsOneWidget);
  expect(tester.getTopLeft(toast).dy, lessThan(80));
  expect(tester.widget<Text>(toast).style?.color, Lavendays.errorInk);
  expect(find.byType(SnackBar), findsNothing);
}

Future<void> _expectSheetEntersFromBelow(
  WidgetTester tester,
  String title,
) async {
  final heading = find.text(title);
  await tester.pump();
  final start = tester.getTopLeft(heading).dy;
  expect(start, greaterThanOrEqualTo(600));

  await tester.pump(const Duration(milliseconds: 150));
  final middle = tester.getTopLeft(heading).dy;
  expect(middle, lessThan(start));

  await tester.pumpAndSettle();
  expect(tester.getTopLeft(heading).dy, lessThan(middle));
}
