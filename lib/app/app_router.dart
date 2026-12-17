import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/design_system/lavendays_gallery.dart';
import '../core/widgets/lavendays_error_toast.dart';
import 'cadence_shell.dart';
import '../features/capture/presentation/screens/capture_screen.dart';
import '../features/auth/presentation/screens/sign_in_screen.dart';
import '../features/auth/presentation/screens/sign_up_screen.dart';
import '../features/auth/presentation/screens/welcome_screen.dart';
import '../features/auth/providers/auth_providers.dart';
import '../features/home/presentation/screens/home_screen.dart';
import '../features/power/presentation/screens/power_screen.dart';
import '../features/profile/presentation/screens/profile_screen.dart';
import '../features/schedule/presentation/screens/schedule_screen.dart';
import '../features/schedule/presentation/screens/today_plan_editor.dart';

class AppRoutes {
  static const welcome = 'welcome';
  static const signUp = 'signUp';
  static const signIn = 'signIn';
  static const home = 'home';
  static const capture = 'capture';
  static const schedule = 'schedule';
  static const power = 'power';
  static const checkIn = 'checkIn';
  static const profile = 'profile';
}

final appRouterProvider = Provider<GoRouter>((ref) {
  late final GoRouter router;

  router = GoRouter(
    initialLocation: '/',
    redirect: (context, state) {
      if (state.matchedLocation == LavendaysGallery.path) return null;
      final authState = ref.read(authStateProvider);

      if (authState is AsyncLoading) {
        return null;
      }

      final user = switch (authState) {
        AsyncData(:final value) => value,
        _ => null,
      };
      final isPublicRoute =
          state.matchedLocation == '/' ||
          state.matchedLocation == '/sign-in' ||
          state.matchedLocation == '/sign-up';

      if (user == null && !isPublicRoute) {
        return '/';
      }

      if (user != null && isPublicRoute) {
        return '/home';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: LavendaysGallery.path,
        builder: (context, state) => const LavendaysGallery(),
      ),
      GoRoute(
        path: '/backlog',
        builder: (context, state) => const BacklogScreen(),
      ),
      GoRoute(
        path: '/',
        name: AppRoutes.welcome,
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: '/sign-up',
        name: AppRoutes.signUp,
        builder: (context, state) =>
            const LavendaysErrorToastHost(child: SignUpScreen()),
      ),
      GoRoute(
        path: '/sign-in',
        name: AppRoutes.signIn,
        builder: (context, state) =>
            const LavendaysErrorToastHost(child: SignInScreen()),
      ),
      GoRoute(
        path: '/check-in',
        name: AppRoutes.checkIn,
        redirect: (context, state) => '/home?section=check-in',
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return CadenceShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                name: AppRoutes.home,
                builder: (context, state) => HomeScreen(
                  showCheckIn:
                      state.uri.queryParameters['section'] == 'check-in',
                  showDeadlines:
                      state.uri.queryParameters['section'] == 'deadlines',
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/schedule',
                name: AppRoutes.schedule,
                builder: (context, state) => ScheduleScreen(
                  showPlan: state.uri.queryParameters['view'] != 'calendar',
                  planDate: DateTime.tryParse(
                    state.uri.queryParameters['date'] ?? '',
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/power',
                name: AppRoutes.power,
                builder: (context, state) => const PowerScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/capture',
                name: AppRoutes.capture,
                builder: (context, state) => const CaptureScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                name: AppRoutes.profile,
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );

  ref.listen(authStateProvider, (_, _) => router.refresh());
  ref.onDispose(router.dispose);

  return router;
});
