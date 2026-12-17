import 'package:cadence_project/features/check_in/check_in.dart';
import 'package:cadence_project/features/schedule/daily_plan.dart';
import 'package:cadence_project/features/schedule/today_plan.dart';
import 'today_plan_test.dart' show MemoryTodayPlans;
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
  test('Smart Plan shows seven calendar dates starting today', () {
    expect(smartPlanDates(DateTime(2026, 11, 11, 22)), [
      for (var day = 11; day <= 17; day++) DateTime(2026, 11, day),
    ]);
    expect(smartPlanDates(DateTime(2026, 12, 29)), [
      for (var day = 29; day <= 31; day++) DateTime(2026, 12, day),
      for (var day = 1; day <= 4; day++) DateTime(2027, 1, day),
    ]);
  });
  testWidgets(
    'Calendar creates, edits and deletes tasks; Smart Plan starts today',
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
            todayPlanRepositoryProvider.overrideWith((ref) {
              final plans = MemoryTodayPlans();
              ref.onDispose(plans.changes.close);
              return plans;
            }),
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
      for (var i = 0; i < 7; i++) {
        final date = DateTime(today.year, today.month, today.day + i);
        final tile = find.byKey(ValueKey('smart-day-$i'));
        expect(
          find.descendant(of: tile, matching: find.text('${date.day}')),
          findsOneWidget,
        );
        expect(tester.widget<InkWell>(tile).onTap, isNotNull);
      }

      expect(find.text('Check in for better timing'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('smart-day-6')));
      await tester.pumpAndSettle();
      expect(
        tester.widget<DailyPlanView>(find.byType(DailyPlanView)).date,
        DateTime(today.year, today.month, today.day + 6),
      );
      expect(tester.takeException(), isNull);
    },
  );
}
