import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cadence_project/features/tasks/tasks_provider.dart';
import 'package:cadence_project/features/schedule/daily_plan.dart';
import 'daily_plan_test.dart' show MemoryPlans;
import 'package:flutter_test/flutter_test.dart';
import 'package:cadence_project/features/check_in/check_in.dart';
import 'package:cadence_project/features/tasks/task.dart';
import 'package:cadence_project/features/schedule/week_plan.dart';

void main() {
  final today = DateTime(2026, 10, 28); // Wednesday
  final checkIn = DailyCheckIn(sleepMinutes: 480, quality: 5, moods: {'Calm'});
  Task task(String id, {int day = 31, int? minutes = 30, bool done = false}) =>
      Task(
        id: id,
        title: id,
        dueDate: DateTime(2026, 10, day),
        estimatedMinutes: minutes,
        isCompleted: done,
      );
  testWidgets(
    'One click rebuilds today and shows persisted unscheduled tasks',
    (tester) async {
      final now = taskDate(DateTime.now());
      final repo = MemoryPlans();
      repo.values['user/${checkInDate(now)}'] = DailyPlan(
        taskIds: ['old'],
        generatedAt: now,
        inputs: '',
        energy: 'High',
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            taskUserIdProvider.overrideWithValue('user'),
            planRepositoryProvider.overrideWithValue(repo),
            checkInProvider(
              checkInDate(now),
            ).overrideWith((ref) => Stream.value(checkIn)),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: WeekPlanButton(
                today: now,
                tasks: [
                  Task(id: 'urgent', title: 'Urgent', dueDate: now),
                  Task(
                    id: 'huge',
                    title: 'Huge task',
                    dueDate: now,
                    estimatedMinutes: 900,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Plan rest of the week'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(TextFormField), findsNothing);
      expect(repo.values['user/${checkInDate(now)}']!.taskIds, ['urgent']);
      expect(find.text('1 tasks unscheduled'), findsOneWidget);
      expect(find.textContaining('Huge task —'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await repo.changes.close();
    },
  );
  test(
    'Includes overdue and distant deadlines; balances equal work across today to Sunday',
    () {
      final result = buildRemainingWeek(
        today: today,
        checkIn: checkIn,
        tasks: [
          task('overdue', day: 27),
          task('complete', done: true),
          ...List.generate(9, (i) => task('next-$i', day: 40)),
        ],
      );
      expect(result.plans.length, 5);
      expect(result.plans.values.first.taskIds.first, 'overdue');
      expect(result.plans.values.map((p) => p.taskIds.length), everyElement(2));
      final ids = result.plans.values.expand((p) => p.taskIds).toList();
      expect(ids.toSet().length, 10);
      expect(ids, isNot(contains('complete')));
      expect(result.unassigned, isEmpty);
    },
  );
  test(
    'Weekly recommendations reserve capacity for work dates and skip pinned tasks',
    () {
      final friday = DateTime(2026, 10, 30);
      final pinned = Task(
        id: 'pinned',
        title: 'Pinned',
        dueDate: today,
        workDate: friday,
        estimatedMinutes: 780,
      );
      final result = buildRemainingWeek(
        today: today,
        checkIn: checkIn,
        tasks: [
          Task.fromMap(pinned.id, pinned.toMap()),
          ...List.generate(5, (i) => task('auto-$i')),
        ],
      );
      expect(result.plans[checkInDate(friday)]!.taskIds, isEmpty);
      expect(
        result.plans.values.expand((plan) => plan.taskIds),
        unorderedEquals(List.generate(5, (i) => 'auto-$i')),
      );
      expect(workScheduledFor([pinned], friday), [pinned]);
      expect(result.unassigned, isEmpty);
    },
  );
  test(
    'Sunday includes today, enforces five slots and spills overdue to unassigned',
    () {
      final result = buildRemainingWeek(
        today: DateTime(2026, 11, 1),
        checkIn: checkIn,
        tasks: List.generate(8, (i) => task('$i', day: 27)),
      );
      expect(result.plans.length, 1);
      expect(result.plans.values.single.taskIds.length, 5);
      expect(result.unassigned.length, 3);
    },
  );
  test(
    'Durations and breaks fit by 22:00, including exact boundary and default',
    () {
      final result = buildRemainingWeek(
        today: DateTime(2026, 11, 1),
        checkIn: checkIn,
        tasks: [
          task('a', minutes: 740),
          task('b', minutes: 30),
          task('c', minutes: 1),
          task('huge', minutes: 781),
        ],
      );
      final plan = result.plans.values.single;
      expect(plan.taskIds, ['a', 'b']);
      expect(540 + plan.durations.values.reduce((a, b) => a + b) + 10, 1320);
      expect(result.unassigned.map((t) => t.id), containsAll(['c', 'huge']));
      final fallback = buildRemainingWeek(
        today: today,
        checkIn: checkIn,
        tasks: [task('unknown', minutes: null)],
      );
      expect(fallback.plans.values.first.durations['unknown'], 30);
    },
  );
  test(
    'Prefers deadlines but retains late tasks when on-time capacity is full',
    () {
      final result = buildRemainingWeek(
        today: today,
        checkIn: checkIn,
        tasks: List.generate(7, (i) => task('$i', day: 28)),
      );
      expect(result.plans.values.first.taskIds.length, 5);
      expect(result.plans.values.expand((p) => p.taskIds).length, 7);
      expect(result.unassigned, isEmpty);
    },
  );
}
