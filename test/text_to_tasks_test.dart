import 'package:cadence_project/features/check_in/check_in.dart';
import 'package:cadence_project/core/widgets/today_widgets.dart';
import 'package:cadence_project/core/widgets/task_detail_widgets.dart';
import 'package:cadence_project/app/app_router.dart';
import 'package:cadence_project/features/schedule/today_plan.dart';
import 'today_plan_test.dart' show MemoryTodayPlans;
import 'package:firebase_auth/firebase_auth.dart';
import 'check_in_test.dart' show MemoryCheckIns;
import 'package:cadence_project/features/capture/data/task_extractor.dart';
import 'package:cadence_project/features/capture/data/demo_task_extractor.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:cadence_project/features/auth/providers/auth_providers.dart';
import 'package:cadence_project/features/capture/presentation/screens/capture_screen.dart';
import 'package:cadence_project/features/home/presentation/screens/home_screen.dart';
import 'package:cadence_project/features/tasks/task.dart';
import 'package:cadence_project/features/tasks/task_repository.dart';
import 'package:cadence_project/features/tasks/task_details_writer.dart';
import 'package:cadence_project/features/tasks/tasks_provider.dart';

class TestIdentity extends Notifier<String?> {
  @override
  String? build() => 'alice';
  void change(String? id) => state = id;
}

final identityProvider = NotifierProvider<TestIdentity, String?>(
  TestIdentity.new,
);

// A controlled repository lets UI tests exercise acknowledgements and failures
// without Firebase credentials. Live Firestore checks are documented separately.
class TestTaskRepository implements TaskRepository {
  @override
  Future<void> setCompletion(
    String userId,
    String taskId,
    bool completed,
  ) async {
    final current = rows[userId]?[taskId];
    if (current == null) throw StateError('Task does not exist.');
    await saveTasks(userId, [
      Task.fromMap(taskId, {...current.toMap(), 'isCompleted': completed}),
    ]);
  }

  @override
  Future<void> setWorkDate(String userId, Task task, DateTime? date) async {
    final current = rows[userId]?[task.id];
    if (current == null || current.workDate != task.workDate) {
      throw StateError('The task work date changed.');
    }
    await saveTasks(userId, [
      Task.fromMap(task.id, {
        ...current.toMap(),
        'workDate': date == null ? null : taskDateKey(date),
      }),
    ]);
  }

  @override
  Future<void> deleteTask(String userId, String taskId) async {
    rows[userId]?.remove(taskId);
    changes.add(null);
  }

  final rows = <String, Map<String, Task>>{};
  final changes = StreamController<void>.broadcast();
  final attempts = <List<Task>>[];
  Completer<void>? saveGate;
  bool failNextSave = false;
  bool failReads = false;

  @override
  Stream<List<Task>> watchTasks(String userId) async* {
    if (failReads) throw StateError('Read failed');
    yield rows[userId]?.values.toList() ?? [];
    await for (final _ in changes.stream) {
      yield rows[userId]?.values.toList() ?? [];
    }
  }

  @override
  Future<void> saveTasks(String userId, List<Task> tasks) async {
    attempts.add(tasks);
    if (saveGate != null) await saveGate!.future;
    if (failNextSave) {
      failNextSave = false;
      throw StateError('Save failed');
    }
    final userRows = rows.putIfAbsent(userId, () => {});
    for (final task in tasks) {
      userRows[task.id] = Task.fromMap(task.id, task.toMap());
    }
    changes.add(null);
  }
}

class _HomeUser extends Fake implements User {
  @override
  String get displayName => 'Alice';
}

class _MemoryTaskDetailsWriter implements TaskDetailsWriter {
  _MemoryTaskDetailsWriter(this.repository);

  final TestTaskRepository repository;

  @override
  Future<void> save(
    String owner,
    Task original,
    Task edited, {
    required TaskWorkSession? previous,
    required DateTime? workDate,
    required int? start,
    required int? duration,
  }) => repository.saveTasks(owner, [edited]);
}

ProviderContainer containerFor(TestTaskRepository repository, {User? user}) =>
    ProviderContainer(
      overrides: [
        checkInRepositoryProvider.overrideWith((ref) {
          final repo = MemoryCheckIns();
          ref.onDispose(repo.changes.close);
          return repo;
        }),
        taskExtractorProvider.overrideWithValue(DemoTaskExtractor()),
        authStateProvider.overrideWith((ref) => Stream.value(user)),
        todayPlanRepositoryProvider.overrideWith((ref) {
          final plans = MemoryTodayPlans();
          ref.onDispose(plans.changes.close);
          return plans;
        }),
        taskUserIdProvider.overrideWith((ref) => ref.watch(identityProvider)),
        taskRepositoryProvider.overrideWithValue(repository),
        taskDetailsWriterProvider.overrideWithValue(
          _MemoryTaskDetailsWriter(repository),
        ),
      ],
    );

void main() {
  test('Confirmation validates drafts and serializes date-only values', () {
    expect(
      () => const TaskDraft(id: '1', title: 'Read').confirm(),
      throwsStateError,
    );
    expect(
      () => TaskDraft(id: '1', title: ' ', dueDate: DateTime(2026)).confirm(),
      throwsStateError,
    );
    final task = TaskDraft(
      id: '1',
      title: ' Read ',
      dueDate: DateTime(2026, 9, 16, 18),
      notes: ' chapter 1 ',
      subject: ' AP Bio ',
    ).confirm();
    expect(task.toMap(), {
      'title': 'Read',
      'dueDate': '2026-09-16',
      'notes': 'chapter 1',
      'subject': 'AP Bio',
      'difficulty': 'medium',
      'isCompleted': false,
      'estimatedMinutes': null,
    });
    final restored = Task.fromMap('1', task.toMap());
    expect(restored.id, task.id);
    expect(restored.dueDate, DateTime(2026, 9, 16));
    expect(restored.notes, 'chapter 1');
    expect(restored.subject, 'AP Bio');
    expect(
      Task.fromMap('legacy', {
        'title': 'Old task',
        'dueDate': '2026-09-16',
        'notes': null,
      }).subject,
      isNull,
    );
    expect(
      Task(
        id: '2',
        title: 'Read',
        dueDate: DateTime(2026),
        notes: ' ',
      ).toMap()['notes'],
      isNull,
    );
    expect(
      () => Task.fromMap('1', {'title': 'Read', 'dueDate': '2026-02-30'}),
      throwsFormatException,
    );
    expect(
      () => Task.fromMap('1', {'title': 'Read', 'dueDate': 'tomorrow'}),
      throwsFormatException,
    );
  });

  test(
    'Account switches and sign-out never expose the previous task list',
    () async {
      final repository = TestTaskRepository();
      final task = Task(id: '1', title: 'Alice task', dueDate: DateTime(2026));
      repository.rows['alice'] = {'1': task};
      final container = containerFor(repository);
      final subscription = container.listen(tasksProvider, (_, _) {});
      addTearDown(() {
        subscription.close();
        container.dispose();
        repository.changes.close();
      });
      await container.read(userTasksProvider('alice').future);
      expect(
        container.read(tasksProvider).asData!.value.single.title,
        'Alice task',
      );
      container.read(identityProvider.notifier).change('bob');
      expect(container.read(tasksProvider).asData?.value, isNull);
      await container.read(userTasksProvider('bob').future);
      expect(container.read(tasksProvider).asData!.value, isEmpty);
      container.read(identityProvider.notifier).change(null);
      expect(container.read(tasksProvider).asData!.value, isEmpty);
      container.read(identityProvider.notifier).change('alice');
      await container.read(userTasksProvider('alice').future);
      expect(container.read(tasksProvider).asData!.value.single.id, '1');
    },
  );

  testWidgets(
    'Review preserves edits on failure, awaits save, and retries the same IDs',
    (tester) async {
      tester.view.physicalSize = const Size(900, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repository = TestTaskRepository()..failNextSave = true;
      final container = containerFor(repository);
      final plans =
          container.read(todayPlanRepositoryProvider) as MemoryTodayPlans;
      plans.values[(user: 'alice', date: checkInDate(DateTime.now()))] =
          TodayPlan();
      final router = GoRouter(
        initialLocation: '/capture',
        routes: [
          GoRoute(path: '/capture', builder: (_, _) => const CaptureScreen()),
          GoRoute(
            path: '/home',
            builder: (_, _) => const Scaffold(body: HomeScreen()),
          ),
        ],
      );
      addTearDown(() {
        router.dispose();
        container.dispose();
        repository.changes.close();
      });
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.tap(find.text('Text'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField),
        'Read today and finish later',
      );
      await tester.pump();
      await tester.tap(find.text('Extract tasks'));
      await tester.pump();
      expect(find.text('Extracting…'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(repository.attempts, isEmpty);
      expect(find.text('Deadline required'), findsOneWidget);
      await tester.ensureVisible(find.byType(Checkbox).last);
      await tester.tap(find.byType(Checkbox).last);
      await tester.pumpAndSettle();
      final addButton = find.widgetWithText(FilledButton, 'Add 4 to backlog');
      expect(tester.widget<FilledButton>(addButton).onPressed, isNull);
      expect(repository.attempts, isEmpty);
      await tester.tap(find.byType(Checkbox).last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byTooltip('Edit task').first);
      await tester.tap(find.byTooltip('Edit task').first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).at(0), '');
      await tester.ensureVisible(find.text('Add 3 to backlog'));
      await tester.tap(find.text('Add 3 to backlog'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a task title'), findsOneWidget);
      await tester.enterText(
        find.byType(TextFormField).at(0),
        'Edited reading',
      );
      await tester.enterText(
        find.byType(TextFormField).at(2),
        'Remember chapter 2',
      );
      await tester.enterText(find.byType(TextFormField).at(1), 'English');
      await tester.ensureVisible(find.byType(Checkbox).at(1));
      await tester.tap(find.byType(Checkbox).at(1));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(Checkbox).at(2));
      await tester.tap(find.byType(Checkbox).at(2));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Add 1 to backlog'));
      await tester.tap(find.text('Add 1 to backlog'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Could not save tasks.'), findsOneWidget);
      expect(find.text('Remember chapter 2'), findsOneWidget);
      expect(repository.rows, isEmpty);
      repository.saveGate = Completer<void>();
      await tester.ensureVisible(find.text('Add 1 to backlog'));
      await tester.tap(find.text('Add 1 to backlog'));
      await tester.pump();
      expect(find.text('Saving…'), findsOneWidget);
      expect(router.routeInformationProvider.value.uri.path, '/capture');
      // Repeated activation while the acknowledgement is pending is disabled.
      final saveButton = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Saving…'),
      );
      expect(saveButton.onPressed, isNull);
      expect(repository.attempts, hasLength(2));
      repository.saveGate!.complete();
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/home');
      expect(find.text('Edited reading'), findsNothing);
      expect(find.text('Review plan'), findsNothing);
      expect(find.text('No tasks scheduled for today.'), findsOneWidget);
      expect(
        repository.attempts[0].single.id,
        repository.attempts[1].single.id,
      );
      expect(repository.rows['alice'], hasLength(1));
      expect(repository.rows['alice']!.values.single.subject, 'English');
      expect(
        repository.rows['alice']!.values.single.notes,
        'Remember chapter 2',
      );
      expect(
        container.read(tasksProvider).asData!.value.single.dueDate,
        taskDate(DateTime.now()),
      );
    },
  );

  testWidgets('Today reflects saved Schedule changes without confirmation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final today = taskDate(DateTime.now());
    final repository = TestTaskRepository()..failReads = true;
    repository.rows['alice'] = {
      'today': Task(
        id: 'today',
        title: 'Due now',
        dueDate: today,
        subject: 'Biology',
      ),
      'overflow': Task(
        id: 'overflow',
        title: 'Long task',
        dueDate: today,
        estimatedMinutes: 900,
      ),
      'later': Task(
        id: 'later',
        title: 'Due later',
        dueDate: DateTime(today.year, today.month, today.day + 3),
        workDate: today,
      ),
    };
    final container = containerFor(repository, user: _HomeUser());
    final plans =
        container.read(todayPlanRepositoryProvider) as MemoryTodayPlans;
    final router = container.read(appRouterProvider);
    router.go('/home');
    addTearDown(() {
      container.dispose();
      repository.changes.close();
    });
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    final name = find.text('Alice');
    final date = find.byType(TodayDateStamp);
    expect(tester.widget<TodayDateStamp>(date).date.day, today.day);
    expect(tester.getTopLeft(name).dx, lessThan(tester.getTopLeft(date).dx));
    final retry = find.text('Could not load today’s plan. Retry');
    expect(retry, findsOneWidget);
    repository.failReads = false;
    await tester.ensureVisible(retry);
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(find.text('Due now'), findsOneWidget);
    expect(find.text('Due later'), findsOneWidget);
    expect(plans.draftsCreated, 1);
    await repository.saveTasks('alice', [
      Task(id: 'new', title: 'New capture', dueDate: today),
    ]);
    await tester.pumpAndSettle();
    expect(
      plans.values.values.single.blocks.any((block) => block.taskId == 'new'),
      isFalse,
    );
    expect(find.text('Review plan'), findsNothing);
    router.go('/schedule?view=plan');
    await tester.pumpAndSettle();
    expect(find.text('Due now'), findsOneWidget);
    expect(find.text('Biology · ${formatDuration(30)}'), findsOneWidget);
    expect(find.text('Confirm plan'), findsNothing);
    await tester.ensureVisible(find.text('Due now'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Due now'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('End at midnight'));
    await tester.enterText(find.byType(TextFormField), '20');
    await tester.tap(find.text('Save timing'));
    await tester.pumpAndSettle();
    expect(plans.values.values.single.windowEnd, midnight);
    expect(
      plans.values.values.single.blocks
          .firstWhere((block) => block.taskId == 'today')
          .duration,
      20,
    );
    router.go('/home');
    await tester.pumpAndSettle();
    expect(find.text('Due now'), findsOneWidget);
    router.go('/schedule');
    await tester.pumpAndSettle();
    expect(find.text('Biology · ${formatDuration(20)}'), findsOneWidget);
    expect(plans.values.values.single.attention, ['overflow']);
    await tester.ensureVisible(find.text('Move to backlog'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Move to backlog'));
    await tester.pumpAndSettle();
    expect(plans.values.values.single.attention, isEmpty);
    await tester.ensureVisible(find.byTooltip('Unschedule Due now'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Unschedule Due now'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Backlog'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Backlog'));
    await tester.pumpAndSettle();
    expect(find.text('New capture'), findsOneWidget);
    expect(find.text('Long task'), findsOneWidget);
    expect(find.text('Due now'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'new capture');
    await tester.pumpAndSettle();
    expect(find.text('Long task'), findsNothing);
    router.go('/home');
    await tester.pumpAndSettle();
    expect(find.text('Due now'), findsNothing);
    expect(find.text('Due later'), findsOneWidget);
    expect(find.text('Tasks that need attention'), findsNothing);
    expect(retry, findsNothing);
    final complete = find.byTooltip('Mark done');
    await tester.ensureVisible(complete);
    await tester.tap(complete);
    await tester.pumpAndSettle();
    expect(repository.rows['alice']!['later']!.isCompleted, isTrue);
    expect(find.text('Due later'), findsOneWidget);
    final undo = find.byTooltip('Undo completion');
    expect(undo, findsOneWidget);
    await tester.tap(undo);
    await tester.pumpAndSettle();
    expect(repository.rows['alice']!['later']!.isCompleted, isFalse);
    expect(find.byTooltip('Mark done'), findsOneWidget);
    await tester.tap(find.text('Due later'));
    await tester.pumpAndSettle();
    expect(find.text('Unscheduled'), findsNothing);
    expect(find.text('Start focus'), findsOneWidget);
    expect(
      tester.widget<TaskDifficultyBars>(find.byType(TaskDifficultyBars)).count,
      2,
    );
    expect(
      find.descendant(
        of: find.byType(TaskDetailDates),
        matching: find.byType(VerticalDivider),
      ),
      findsOneWidget,
    );
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check-in'));
    await tester.pumpAndSettle();
    expect(find.text('When did you wake up?'), findsOneWidget);
    expect(find.text('Due now'), findsNothing);
    await tester.tap(find.text('Deadlines'));
    await tester.pumpAndSettle();
    expect(find.textContaining('coming up').hitTestable(), findsOneWidget);

    await repository.saveTasks('alice', [
      Task(
        id: 'unscheduled',
        title: 'Read before class',
        dueDate: today.add(const Duration(days: 1)),
      ),
    ]);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Read before class'));
    await tester.pumpAndSettle();
    expect(find.text('Unscheduled'), findsOneWidget);
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'Read chapter two',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(repository.rows['alice']!['unscheduled']!.title, 'Read chapter two');
    expect(find.text('Read chapter two'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Read chapter two'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.add_a_photo_outlined));
    await tester.pumpAndSettle();
    expect(find.byType(CaptureScreen), findsOneWidget);
    expect(find.text('Capture'), findsOneWidget);

    router.go('/check-in');
    await tester.pumpAndSettle();
    expect(
      router.routeInformationProvider.value.uri.queryParameters['section'],
      'check-in',
    );
    expect(find.text('When did you wake up?'), findsOneWidget);
    final plan = find.text('Plan');
    await tester.ensureVisible(plan);
    await tester.pumpAndSettle();
    await tester.tap(plan);
    await tester.pumpAndSettle();
    expect(find.text('Due now'), findsNothing);
    expect(plans.draftsCreated, 1);
  });
}
