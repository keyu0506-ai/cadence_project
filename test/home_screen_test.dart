import 'dart:async';
import 'package:cadence_project/features/check_in/check_in.dart';
import 'package:cadence_project/core/design_system/lavendays.dart';
import 'package:cadence_project/core/widgets/today_widgets.dart';
import 'package:cadence_project/features/auth/providers/auth_providers.dart';
import 'package:cadence_project/features/home/presentation/screens/home_screen.dart';
import 'package:cadence_project/features/schedule/today_plan.dart';
import 'package:cadence_project/features/tasks/task.dart';
import 'package:cadence_project/features/tasks/tasks_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  testWidgets(
    'Only the imminent or active block is featured as the clock advances',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 850);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final clock = StreamController<DateTime>();
      addTearDown(clock.close);
      final today = DateTime(2026, 12, 16);
      final tasks = [
        Task(id: 'past', title: 'Earlier', dueDate: today),
        Task(id: 'done', title: 'Completed', dueDate: today, isCompleted: true),
        Task(
          id: 'next',
          title: 'Complete homework assignment',
          dueDate: DateTime(2026, 12, 15),
        ),
        Task(id: 'later', title: 'Read notes', dueDate: today),
      ];
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            focusClockProvider.overrideWith((ref) => clock.stream),
            authStateProvider.overrideWith((ref) => Stream.value(null)),
            tasksProvider.overrideWithValue(AsyncData(tasks)),
            todayPlanProvider.overrideWithValue(
              AsyncData(
                TodayPlan(
                  blocks: const [
                    TodayBlock('past', 600, 45),
                    TodayBlock('done', 1065, 15),
                    TodayBlock('next', 1080, 45),
                    TodayBlock('later', 1125, 30),
                  ],
                ),
              ),
            ),
            initializeTodayPlanProvider.overrideWith((ref) async {}),
          ],
          child: MaterialApp(
            theme: buildLavendaysTheme(),
            home: const Scaffold(body: HomeScreen()),
          ),
        ),
      );
      Future<void> at(int hour, int minute, String? title) async {
        clock.add(DateTime(2026, 12, 16, hour, minute));
        await tester.pumpAndSettle();
        final featured = tester
            .widgetList<TodayTimelineCard>(find.byType(TodayTimelineCard))
            .where((card) => card.highlighted);
        expect(featured.map((card) => card.title), [if (title != null) title]);
        expect(
          find.text('Start focus'),
          title == null ? findsNothing : findsOneWidget,
        );
      }

      List<double?> segments() => tester
          .widgetList<TodayTimelineCard>(find.byType(TodayTimelineCard))
          .map((card) => card.progressToNext)
          .toList();
      await at(9, 59, tasks.first.title);
      expect(segments(), [0, 0, 0, null]);
      await at(17, 44, null);
      await at(17, 45, tasks[2].title);
      expect(find.text('Overdue'), findsOneWidget);
      expect(find.text('Medium'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Start focus'),
            )
            .onPressed,
        isNull,
      );
      await at(18, 0, tasks[2].title);
      expect(segments(), [1, 1, 0, null]);
      await at(18, 30, tasks[2].title);
      expect(segments(), [1, 1, closeTo(2 / 3, .0001), null]);
      await at(18, 44, tasks[2].title);
      await at(18, 45, tasks[3].title);
      expect(find.text('Overdue'), findsNothing);
      await at(19, 15, null);
      expect(segments(), [1, 1, 1, null]);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Today tabs work at compact width with larger text', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 760);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/home',
          builder: (context, state) => Scaffold(
            body: HomeScreen(
              showDeadlines:
                  state.uri.queryParameters['section'] == 'deadlines',
              showCheckIn: state.uri.queryParameters['section'] == 'check-in',
            ),
          ),
        ),
        GoRoute(
          path: '/schedule',
          builder: (context, state) => Scaffold(
            body: Text('Schedule: ${state.uri.queryParameters['view']}'),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    final task = Task(
      id: 'biology',
      title: 'Review the biology notes and outline the lab report',
      dueDate: DateTime.now().add(const Duration(days: 2)),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          focusClockProvider.overrideWith(
            (ref) => Stream.value(DateTime(2026, 12, 16, 8, 45)),
          ),
          authStateProvider.overrideWith((ref) => Stream.value(null)),
          tasksProvider.overrideWithValue(AsyncData([task])),
          todayPlanProvider.overrideWithValue(
            AsyncData(TodayPlan(blocks: [TodayBlock(task.id, 540, 30)])),
          ),
          initializeTodayPlanProvider.overrideWith((ref) async {}),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          theme: buildLavendaysTheme(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(1.8)),
            child: child!,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('1 task · 30 min'), findsOneWidget);
    expect(find.text(task.title), findsOneWidget);
    expect(find.text('1 coming up'), findsNothing);

    await tester.tap(find.text('Deadlines'));
    await tester.pumpAndSettle();
    expect(find.text('1 coming up'), findsOneWidget);
    expect(find.text('1 task · 30 min'), findsNothing);

    await tester.tap(find.text('Check-in'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in to save your check-in.'), findsOneWidget);
    expect(find.text('1 coming up'), findsNothing);

    await tester.tap(find.text('Plan'));
    await tester.pumpAndSettle();
    expect(find.text('1 task · 30 min'), findsOneWidget);
    expect(find.text('Sign in to save your check-in.'), findsNothing);
    expect(
      find.byWidgetPredicate(
        (widget) => widget is TodayPaper && widget.highlighted,
      ),
      findsOneWidget,
    );
    expect(find.text('Review plan'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
