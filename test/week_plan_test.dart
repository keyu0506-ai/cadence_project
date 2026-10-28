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
  testWidgets('Preview requires manual limit and save leaves today untouched', (
    tester,
  ) async {
    final now = taskDate(DateTime.now());
    if (now.weekday == DateTime.sunday) return;
    final repo = MemoryPlans();
    final preserved = DailyPlan(
      taskIds: ['reserved'],
      generatedAt: now,
      inputs: '',
      energy: 'High',
    );
    repo.values['user/${checkInDate(now)}'] = preserved;
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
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
                Task(id: 'reserved', title: 'Reserved', dueDate: tomorrow),
                Task(
                  id: 'next',
                  title: 'Next',
                  dueDate: tomorrow,
                  estimatedMinutes: 30,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Plan rest of week'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Preview'));
    await tester.pumpAndSettle();
    expect(find.text('Enter 1–1440 minutes'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('weekly-limit')), '60');
    await tester.tap(find.text('Preview'));
    await tester.pumpAndSettle();
    expect(find.text('Review weekly plan'), findsOneWidget);
    expect(repo.writes, 0);
    await tester.tap(find.text('Save weekly plan'));
    await tester.pumpAndSettle();
    expect(repo.values['user/${checkInDate(now)}'], same(preserved));
    expect(repo.values['user/${checkInDate(tomorrow)}']!.taskIds, ['next']);
    expect(
      repo
          .values['user/${checkInDate(tomorrow)}']!
          .weekInfo['workLimitMinutes'],
      60,
    );
    await tester.pumpWidget(const SizedBox());
    await repo.changes.close();
  });

  test('Preserves today, assigns once, respects deadlines and work limits', () {
    final result = buildRemainingWeek(
      today: today,
      checkIn: checkIn,
      reservedToday: {'today'},
      workLimitMinutes: 60,
      tasks: [
        task('today'),
        task('done', done: true),
        task('overdue', day: 27),
        task('urgent', day: 29, minutes: 60),
        task('large', minutes: 90),
        task('a'),
        task('b', minutes: null),
        task('c'),
        task('later', day: 35),
      ],
    );
    expect(result.plans.keys, [
      '2026-10-29',
      '2026-10-30',
      '2026-10-31',
      '2026-11-01',
    ]);
    final ids = result.plans.values.expand((p) => p.taskIds).toList();
    expect(ids.toSet().length, ids.length);
    expect(ids, containsAll(['urgent', 'a', 'b', 'c']));
    expect(ids, isNot(contains('today')));
    expect(ids, isNot(contains('done')));
    expect(result.plans['2026-10-29']!.taskIds, ['urgent']);
    expect(
      result.unassigned.map((t) => t.id),
      containsAll(['overdue', 'large']),
    );
    for (final plan in result.plans.values) {
      expect(plan.taskIds.length, lessThanOrEqualTo(5));
      expect(
        plan.durations.values.fold<int>(0, (a, b) => a + b),
        lessThanOrEqualTo(60),
      );
      expect(plan.weekInfo['workLimitMinutes'], 60);
    }
  });
  test('Five-task cap and Sunday boundary', () {
    final result = buildRemainingWeek(
      today: DateTime(2026, 10, 31),
      checkIn: checkIn,
      reservedToday: {},
      workLimitMinutes: 300,
      tasks: List.generate(8, (i) => task('$i', day: 32)),
    );
    expect(result.plans.length, 1);
    expect(result.plans.values.single.taskIds.length, 5);
    expect(result.unassigned.length, 3);
    expect(
      buildRemainingWeek(
        today: DateTime(2026, 11, 1),
        tasks: [],
        checkIn: checkIn,
        reservedToday: {},
        workLimitMinutes: 60,
      ).plans,
      isEmpty,
    );
  });
  test(
    'Missing duration uses 30 minutes and oversized tasks remain unscheduled',
    () {
      final result = buildRemainingWeek(
        today: today,
        checkIn: checkIn,
        reservedToday: {},
        workLimitMinutes: 20,
        tasks: [task('unknown', minutes: null)],
      );
      expect(result.plans.values.every((p) => p.taskIds.isEmpty), isTrue);
      expect(result.unassigned.single.id, 'unknown');
      expect(
        () => buildRemainingWeek(
          today: today,
          checkIn: checkIn,
          reservedToday: {},
          workLimitMinutes: 0,
          tasks: [],
        ),
        throwsArgumentError,
      );
    },
  );
}
