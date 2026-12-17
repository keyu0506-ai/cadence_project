import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/app_router.dart';
import '../../../../app/cadence_theme.dart';
import '../../../../core/design_system/lavendays.dart';
import '../../../../core/widgets/lavendays_widgets.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Lavendays.canvas,
      body: SafeArea(
        minimum: const EdgeInsets.fromLTRB(
          Lavendays.space5,
          Lavendays.space8,
          Lavendays.space5,
          Lavendays.space8,
        ),
        child: CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const LavendaysClockTile(),
                          const SizedBox(height: Lavendays.space6),
                          const Text(
                            LavendaysBrand.name,
                            textAlign: TextAlign.center,
                            style: Lavendays.display,
                          ),
                          const SizedBox(height: Lavendays.space2),
                          Text(
                            'Your day, in full bloom',
                            textAlign: TextAlign.center,
                            style: Lavendays.body.copyWith(
                              color: Lavendays.secondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: Lavendays.space6),
                  Button(
                    label: 'Create an account',
                    onPressed: () => context.pushNamed(AppRoutes.signUp),
                  ),
                  const SizedBox(height: Lavendays.space3),
                  Button(
                    label: 'Log in',
                    variant: ButtonVariant.secondary,
                    onPressed: () => context.pushNamed(AppRoutes.signIn),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
