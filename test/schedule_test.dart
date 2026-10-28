import 'package:cadence_project/features/check_in/check_in.dart';
import 'package:cadence_project/features/schedule/daily_plan.dart';
import 'daily_plan_test.dart' show MemoryPlans;
import 'check_in_test.dart' show MemoryCheckIns;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cadence_project/features/schedule/presentation/screens/schedule_screen.dart';
import 'package:cadence_project/features/tasks/task.dart';
import 'package:cadence_project/features/tasks/tasks_provider.dart';
import 'text_to_tasks_test.dart' show TestTaskRepository;

void main() {
  test('Week starts Monday across month and year boundaries', () {
    expect(weekStart(DateTime(2026, 10, 18)), DateTime(2026, 10, 12));
    expect(weekStart(DateTime(2026, 10, 19)), DateTime(2026, 10, 19));
    expect(weekStart(DateTime(2027, 1, 1)), DateTime(2026, 12, 28));
  });
  testWidgets(
    'Calendar creates, edits and deletes tasks; Smart Plan stays in this week',
    (tester) async {
      tester.view.physicalSize = const Size(390, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repo = TestTaskRepository();
      addTearDown(repo.changes.close);
      final today = taskDate(DateTime.now());
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            planRepositoryProvider.overrideWith((ref) {
              final plans = MemoryPlans();
              ref.onDispose(plans.changes.close);
              return plans;
            }),
            checkInRepositoryProvider.overrideWith((ref) {
              final repo = MemoryCheckIns();
              ref.onDispose(repo.changes.close);
              return repo;
            }),
            taskUserIdProvider.overrideWithValue('user'),
            taskRepositoryProvider.overrideWithValue(repo),
          ],
          child: const MaterialApp(home: Scaffold(body: ScheduleScreen())),
        ),
      );
      await tester.pumpAndSettle();
      final day = find.byKey(
        ValueKey('day-${today.year}-${today.month}-${today.day}'),
      );
      await tester.ensureVisible(day);
      expect(
        tester.getSize(day).height,
        greaterThan(tester.getSize(day).width),
      );
      await tester.tap(day);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a task title'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).first, 'Calendar task');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(repo.rows['user']!.values.single.dueDate, today);
      await tester.tap(day);
      await tester.pumpAndSettle();
      expect(find.text('Add task'), findsOneWidget);
      await tester.tap(find.byTooltip('Mark done'));
      await tester.pumpAndSettle();
      expect(repo.rows['user']!.values.single.isCompleted, isTrue);
      expect(
        tester.widget<Text>(find.text('Calendar task').last).style!.decoration,
        TextDecoration.lineThrough,
      );
      await tester.tap(find.byTooltip('Undo completion'));
      await tester.pumpAndSettle();
      expect(repo.rows['user']!.values.single.isCompleted, isFalse);
      await tester.tap(find.text('Calendar task').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, 'Edited task');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(repo.rows['user']!.values.single.title, 'Edited task');
      await tester.tap(find.byTooltip('Delete task'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete').last);
      await tester.pumpAndSettle();
      expect(repo.rows['user'], isEmpty);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Smart Plan'));
      await tester.tap(find.text('Smart Plan'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Previous month'), findsNothing);
      for (var i = 0; i < today.weekday - 1; i++) {
        expect(
          tester.widget<InkWell>(find.byKey(ValueKey('smart-day-$i'))).onTap,
          isNull,
        );
      }
      expect(
        tester
            .widget<InkWell>(
              find.byKey(ValueKey('smart-day-${today.weekday - 1}')),
            )
            .onTap,
        isNotNull,
      );

      expect(
        find.text('Check in to personalize today’s plan.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
