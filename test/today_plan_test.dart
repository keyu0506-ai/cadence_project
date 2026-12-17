import 'dart:async';

import 'package:cadence_project/features/check_in/check_in.dart';
import 'package:cadence_project/features/schedule/today_plan.dart';
import 'package:cadence_project/features/tasks/task.dart';
import 'package:flutter_test/flutter_test.dart';

class MemoryTodayPlans implements TodayPlanRepository {
  final values = <TodayPlanKey, TodayPlan>{};
  final changes = StreamController<TodayPlanKey>.broadcast();
  int draftsCreated = 0;

  @override
  Stream<TodayPlan?> watch(TodayPlanKey key) => Stream.multi((controller) {
    final subscription = changes.stream.listen((changed) {
      if (changed == key) controller.add(values[key]);
    });
    controller.onCancel = subscription.cancel;
    controller.add(values[key]);
  });

  @override
  Future<void> ensure(TodayPlanKey key, List<Task> tasks, DateTime now) async {
    if (values.containsKey(key)) return;
    draftsCreated++;
    values[key] = generateTodayPlan(
      tasks,
      DateTime(now.year, now.month, now.day, 9),
    );
    changes.add(key);
  }

  @override
  Future<void> save(TodayPlanKey key, TodayPlan plan) async {
    if (values[key]?.revision != plan.revision - 1) {
      throw StateError('Plan changed');
    }
    values[key] = plan;
    changes.add(key);
  }
}

void main() {
  final date = DateTime(2026, 11, 18);
  Task task(
    String id,
    int due, {
    int minutes = 30,
    TaskDifficulty difficulty = TaskDifficulty.medium,
  }) => Task(
    id: id,
    title: id,
    dueDate: DateTime(2026, 11, 18 + due),
    estimatedMinutes: minutes,
    difficulty: difficulty,
  );

  test('Ranked plans have at most five tasks and leave 30-minute breaks', () {
    final plan = generateTodayPlan([
      task('recent overdue', -1),
      task('later', 3),
      task('oldest', -8),
      task('tomorrow', 1),
      task('today', 0),
      task('outside horizon', 8),
      task('six', 4),
      task('seven', 5),
      task('too long', 2, minutes: 721),
    ], date);
    expect(plan.blocks.map((block) => block.taskId), [
      'today',
      'tomorrow',
      'oldest',
      'recent overdue',
      'later',
    ]);
    expect(plan.attention, ['too long']);
    for (final (index, block) in plan.blocks.skip(1).indexed) {
      expect(block.start - plan.blocks[index].end, 30);
    }
  });

  test('Late login respects the window and a task can end at midnight', () {
    final nearClose = generateTodayPlan([
      task('fits', 0),
      task('extra', 1),
    ], DateTime(2026, 11, 18, 20, 26));
    expect(nearClose.blocks.single.end, defaultWorkdayEnd);
    expect(nearClose.attention, ['extra']);
    expect(
      generateTodayPlan([task('today', 0)], DateTime(2026, 11, 18, 21)).blocks,
      isEmpty,
    );
    expect(fitsToday(const TodayBlock('last', 1410, 30), [], midnight), isTrue);
    expect(
      fitsToday(const TodayBlock('last', 1410, 31), [], midnight),
      isFalse,
    );
  });

  test(
    'Older saved plans use their latest blocks and gain the new break spacing',
    () {
      final old = TodayPlan(
        blocks: [
          for (var i = 0; i < 6; i++) TodayBlock('task-$i', 540 + i * 40, 30),
        ],
      ).toMap()..['confirmed'] = null;
      final restored = TodayPlan.fromMap(old);
      expect(restored.blocks.map((block) => block.start), [
        540,
        600,
        660,
        720,
        780,
      ]);
      expect(restored.attention, ['task-5']);
      final saved = TodayPlan.fromMap(restored.edit(blocks: []).toMap());
      expect(saved.blocks, isEmpty);
      expect(saved.attention, ['task-5']);
    },
  );

  test(
    'Check-in places hard work near the peak and preserves manual blocks',
    () {
      final tasks = {
        'hard': task('hard', 0, difficulty: TaskDifficulty.difficult),
        'light': task('light', 0, difficulty: TaskDifficulty.easy),
        'fixed': task('fixed', 0),
      };
      const fixed = TodayBlock('fixed', 720, 30, manual: true);
      final plan = TodayPlan(
        blocks: [
          const TodayBlock('hard', 540, 30),
          const TodayBlock('light', 600, 30),
          fixed,
        ],
      );
      final entry = DailyCheckIn(
        sleepMinutes: 480,
        wakeMinutes: 480,
        quality: 5,
        moods: {'Energized'},
      );
      final blocks = retimeForFocus(plan, tasks, entry, workdayStart);
      expect(blocks, contains(same(fixed)));
      expect(blocks.singleWhere((block) => block.taskId == 'hard').start, 645);
      for (final block in blocks) {
        expect(
          fitsToday(
            block,
            blocks.where((other) => other != block),
            plan.windowEnd,
          ),
          isTrue,
        );
      }
    },
  );
}
