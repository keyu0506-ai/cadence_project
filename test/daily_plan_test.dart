import 'text_to_tasks_test.dart' show TestTaskRepository;
import 'dart:async';
import 'package:cadence_project/features/check_in/check_in.dart';
import 'package:cadence_project/features/schedule/daily_plan.dart';
import 'package:cadence_project/features/tasks/task.dart';
import 'package:cadence_project/features/tasks/tasks_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'check_in_test.dart' show MemoryCheckIns;

class MemoryPlans extends PlanRepository {
  final values = <String, DailyPlan>{};
  final changes = StreamController<void>.broadcast();
  bool fail = false;
  int writes = 0;
  @override
  Stream<DailyPlan?> watch(String user, String date) async* {
    yield values['$user/$date'];
    await for (final _ in changes.stream) {
      yield values['$user/$date'];
    }
  }

  @override
  Future<void> save(String user, String date, DailyPlan plan) async {
    if (fail) throw StateError('offline');
    writes++;
    values['$user/$date'] = DailyPlan.fromMap(plan.toMap());
    changes.add(null);
  }
}

void main() {
  final today = taskDate(DateTime.now());
  final high = DailyCheckIn(
    sleepMinutes: 480,
    quality: 5,
    moods: {'Energized'},
    wakeMinutes: 420,
  );
  final low = DailyCheckIn(
    sleepMinutes: 180,
    quality: 1,
    moods: {'Tired'},
    wakeMinutes: 420,
  );
  Task task(
    String id, {
    int days = 0,
    TaskDifficulty difficulty = TaskDifficulty.easy,
    int? minutes = 30,
    bool done = false,
  }) => Task(
    id: id,
    title: id,
    dueDate: DateTime(today.year, today.month, today.day + days),
    difficulty: difficulty,
    estimatedMinutes: minutes,
    isCompleted: done,
  );

  test('Urgency overrides energy; seven-day horizon and completion filter', () {
    final tasks = [
      task('future', days: 7),
      task('outside', days: 8),
      task('done', done: true),
      task('hard', difficulty: TaskDifficulty.difficult),
      task('easy'),
      task('overdue', days: -1, difficulty: TaskDifficulty.difficult),
      task('older', days: -2),
    ];
    expect(rankPlanTasks(tasks, today, 'High').map((t) => t.id), [
      'older',
      'overdue',
      'hard',
      'easy',
      'future',
    ]);
    expect(rankPlanTasks(tasks, today, 'Low').map((t) => t.id), [
      'older',
      'overdue',
      'easy',
      'hard',
      'future',
    ]);
  });

  test(
    'Duration direction, medium preference, stable ties and unknown duration',
    () {
      final tasks = [
        task('long', minutes: 120),
        task('short'),
        task('unknown', minutes: null),
        task('medium', difficulty: TaskDifficulty.medium),
        task('hard', difficulty: TaskDifficulty.difficult),
      ];
      expect(rankPlanTasks(tasks, today, 'High').map((t) => t.id), [
        'hard',
        'medium',
        'long',
        'short',
        'unknown',
      ]);
      expect(rankPlanTasks(tasks, today, 'Medium').map((t) => t.id), [
        'medium',
        'short',
        'long',
        'unknown',
        'hard',
      ]);
      expect(
        rankPlanTasks([task('b'), task('a')], today, 'Low').map((t) => t.id),
        ['a', 'b'],
      );
    },
  );

  test('Timeline caps legacy plans, retains completion, and saves timing', () {
    final tasks = List.generate(8, (i) => task('$i', done: i == 0));
    final plan = DailyPlan(
      taskIds: tasks.map((t) => t.id).toList(),
      generatedAt: today,
      inputs: '',
      energy: 'High',
      startMinutes: 600,
      durations: {'0': 120},
      breaks: {'0': 0},
    );
    expect(plan.visibleTasks(tasks).length, 5);
    expect(plan.visibleTasks(tasks).first.isCompleted, isTrue);
    final saved = DailyPlan.fromMap(plan.withTiming(pauses: {'0': 25}).toMap());
    expect(saved.startMinutes, 600);
    expect(saved.duration(tasks.first), 120);
    expect(saved.pause('0'), 25);
    expect(saved.taskIds.length, 5);
  });

  test('Dragging keeps breaks in slots and clears explicit start times', () {
    final tasks = [task('a'), task('b'), task('c', done: true)];
    final plan = DailyPlan(
      taskIds: ['a', 'b', 'c'],
      generatedAt: today,
      inputs: '',
      energy: 'High',
      startMinutes: 600,
      breaks: {'a': 10, 'b': 20},
      starts: {'c': 900},
      durations: {'c': 60},
    );
    final moved = DailyPlan.fromMap(plan.rearrange(tasks, 2, 0).toMap());
    expect(moved.taskIds, ['c', 'a', 'b']);
    expect(moved.pause('c'), 10);
    expect(moved.pause('a'), 20);
    expect(moved.starts, isEmpty);
    expect(moved.visibleTasks(tasks).first.isCompleted, isTrue);
    final edited = moved.editBlock(tasks.first, 720, 45);
    expect(edited.blockStart('a', 680), 720);
    expect(edited.blockStart('a', 750), 750);
    expect(edited.duration(tasks.first), 45);
    expect(edited.manuallyEdited, isTrue);
  });

  testWidgets(
    'Focus editor validates and returns task details and plan start',
    (tester) async {
      ({Task task, int start})? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await showDialog<({Task task, int start})>(
                    context: context,
                    builder: (_) => PlanTaskEditor(
                      task: task('a'),
                      start: 600,
                      duration: 30,
                      earliest: 580,
                    ),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(1), '08:00');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(
        find.text('Start must follow the previous task and break'),
        findsOneWidget,
      );
      await tester.enterText(fields.at(0), 'Edited');
      await tester.enterText(fields.at(1), '10:30');
      await tester.enterText(fields.at(2), '45');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(result!.task.title, 'Edited');
      expect(result!.task.estimatedMinutes, 45);
      expect(result!.start, 630);
    },
  );

  testWidgets(
    'Changing work date hides a recommendation, shows it on the destination, and supports undo',
    (tester) async {
      final tomorrow = DateTime(today.year, today.month, today.day + 1);
      final quiz = task('Quiz', days: 2);
      final taskRepo = TestTaskRepository();
      final checks = MemoryCheckIns();
      final plans = MemoryPlans();
      await taskRepo.saveTasks('user', [quiz]);
      await checks.save('user', checkInDate(today), high);
      await plans.save(
        'user',
        checkInDate(today),
        DailyPlan(
          taskIds: [quiz.id],
          generatedAt: today,
          inputs: '{}',
          energy: 'High',
        ),
      );
      final day = ValueNotifier(today);
      addTearDown(day.dispose);
      addTearDown(taskRepo.changes.close);
      addTearDown(checks.changes.close);
      addTearDown(plans.changes.close);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            taskUserIdProvider.overrideWithValue('user'),
            taskRepositoryProvider.overrideWithValue(taskRepo),
            checkInRepositoryProvider.overrideWithValue(checks),
            planRepositoryProvider.overrideWithValue(plans),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: Consumer(
                builder: (context, ref, _) {
                  final tasks = ref.watch(tasksProvider).asData?.value ?? [];
                  return ValueListenableBuilder(
                    valueListenable: day,
                    builder: (context, date, _) => SingleChildScrollView(
                      child: DailyPlanView(
                        key: ValueKey(date),
                        date: date,
                        today: today,
                        tasks: tasks,
                        onViewDate: (value) => day.value = value,
                        taskBuilder: (task) => Text(task.title),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> moveQuiz() async {
        await tester.tap(find.text('Change work date'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Choose a date'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Switch to input'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byType(TextFormField),
          '${tomorrow.month}/${tomorrow.day}/${tomorrow.year}',
        );
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Save work date'));
        await tester.pumpAndSettle();
      }

      await moveQuiz();
      expect(find.text('Quiz'), findsNothing);
      expect(taskRepo.rows['user']![quiz.id]!.workDate, tomorrow);
      expect(taskRepo.rows['user']![quiz.id]!.dueDate, quiz.dueDate);
      await tester.tap(find.text('View day'));
      await tester.pumpAndSettle();
      expect(find.text('1 FOCUS BLOCKS'), findsOneWidget);
      expect(find.byKey(const ValueKey('plan-task-Quiz')), findsOneWidget);
      expect(find.text('Quiz'), findsOneWidget);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(find.text('Quiz'), findsNothing);
      day.value = today;
      await tester.pumpAndSettle();
      expect(find.text('Quiz'), findsOneWidget);
      await moveQuiz();
      expect(find.text('Undo'), findsOneWidget);
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
      expect(find.text('Undo'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'Only refresh reranks; persists on remount; failures preserve plan',
    (tester) async {
      tester.view.physicalSize = const Size(390, 1100);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final taskRepo = TestTaskRepository();
      addTearDown(taskRepo.changes.close);
      final checks = MemoryCheckIns();
      final plans = MemoryPlans();
      final date = checkInDate(today);
      var tasks = [
        task('easy'),
        task('hard', difficulty: TaskDifficulty.difficult),
      ];
      final container = ProviderContainer(
        overrides: [
          taskUserIdProvider.overrideWithValue('user'),
          taskRepositoryProvider.overrideWithValue(taskRepo),
          checkInRepositoryProvider.overrideWithValue(checks),
          planRepositoryProvider.overrideWithValue(plans),
        ],
      );
      Future<void> mount() async {
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(
                  child: DailyPlanView(
                    date: today,
                    today: today,
                    tasks: tasks,
                    taskBuilder: (t) => Text('Task ${t.id}'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await mount();
      expect(
        find.text('Check in to personalize today’s plan.'),
        findsOneWidget,
      );
      expect(find.text('Generate plan'), findsNothing);
      await checks.save('user', date, high);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Generate plan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Suggested break'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), '20');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(plans.values['user/$date']!.pause('hard'), 20);
      expect(plans.values['user/$date']!.taskIds, ['hard', 'easy']);
      await tester.tap(find.byTooltip('Mark done').first);
      await tester.pumpAndSettle();
      expect(taskRepo.rows['user']!['hard']!.isCompleted, isTrue);
      tasks = [task('easy'), taskRepo.rows['user']!['hard']!];
      await mount();
      await tester.tap(find.byTooltip('Undo completion'));
      await tester.pumpAndSettle();
      expect(taskRepo.rows['user']!['hard']!.isCompleted, isFalse);
      tasks = [task('easy'), taskRepo.rows['user']!['hard']!];
      await mount();
      final original = plans.values['user/$date']!;
      expect(original.taskIds, ['hard', 'easy']);
      await checks.save('user', date, low);
      await tester.pumpAndSettle();
      expect(plans.writes, 2);
      expect(
        find.text('Updates available · refresh to reorder'),
        findsOneWidget,
      );
      expect(
        tester.getTopLeft(find.text('hard')).dy,
        lessThan(tester.getTopLeft(find.text('easy')).dy),
      );
      tasks = [...tasks, task('new', days: -1)];
      await mount();
      expect(find.text('new'), findsNothing);
      plans.fail = true;
      await tester.tap(find.byTooltip('Refresh plan'));
      await tester.pumpAndSettle();
      expect(plans.values['user/$date'], same(original));
      expect(find.textContaining('Could not confirm saving'), findsOneWidget);
      plans.fail = false;
      await tester.tap(find.byTooltip('Refresh plan'));
      await tester.pumpAndSettle();
      expect(plans.values['user/$date']!.taskIds, ['new', 'easy', 'hard']);
      expect(plans.values['user/$date']!.pause('hard'), 10);
      expect(plans.values['user/$date']!.startMinutes, original.startMinutes);
      tasks = [task('easy', done: true), task('new', days: -1)];
      await mount();
      expect(find.text('easy'), findsOneWidget);
      expect(find.text('hard'), findsNothing);
      expect(plans.writes, 3);
      await tester.pumpWidget(const SizedBox());
      await mount();
      expect(find.text('new'), findsOneWidget);
      expect(plans.writes, 3);
      final handle = find.descendant(
        of: find.byKey(const ValueKey('plan-task-easy')),
        matching: find.byIcon(Icons.drag_indicator),
      );
      final target = find.byKey(const ValueKey('plan-task-new'));
      await tester.ensureVisible(handle);
      await tester.drag(
        handle,
        tester.getCenter(target) - tester.getCenter(handle),
      );
      await tester.pumpAndSettle();
      expect(plans.values['user/$date']!.taskIds, ['easy', 'new']);
      await tester.tap(find.byTooltip('Refresh plan'));
      await tester.pumpAndSettle();
      expect(find.text('Replace your custom plan?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(plans.values['user/$date']!.taskIds, ['easy', 'new']);
      await tester.pumpWidget(const SizedBox());
      container.dispose();
      await checks.changes.close();
      await plans.changes.close();
    },
  );
}
