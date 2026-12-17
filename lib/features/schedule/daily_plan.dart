import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:flutter/material.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';

import '../check_in/check_in.dart';

import '../tasks/task.dart';
import '../tasks/task_repository.dart';

import '../tasks/tasks_provider.dart';

List<Task> eligiblePlanTasks(List<Task> tasks, DateTime date) {
  final end = DateTime(date.year, date.month, date.day + 7);

  return tasks.where((t) => !t.isCompleted && !t.dueDate.isAfter(end)).toList();
}

List<Task> rankPlanTasks(
  List<Task> tasks,
  DateTime date,
  String energy, {
  bool includeAll = false,
}) {
  final ranked = includeAll
      ? tasks.where((t) => !t.isCompleted).toList()
      : eligiblePlanTasks(tasks, date);

  final levels = energy == 'High'
      ? [TaskDifficulty.difficult, TaskDifficulty.medium, TaskDifficulty.easy]
      : energy == 'Medium'
      ? [TaskDifficulty.medium, TaskDifficulty.easy, TaskDifficulty.difficult]
      : [TaskDifficulty.easy, TaskDifficulty.medium, TaskDifficulty.difficult];

  ranked.sort((a, b) {
    var result = a.dueDate.compareTo(b.dueDate);

    if (result != 0) return result;

    result = levels
        .indexOf(a.difficulty)
        .compareTo(levels.indexOf(b.difficulty));

    if (result != 0) return result;

    // Unknown durations follow known durations; never invent an estimate.

    if (a.estimatedMinutes == null && b.estimatedMinutes != null) return 1;

    if (b.estimatedMinutes == null && a.estimatedMinutes != null) return -1;

    result = (a.estimatedMinutes ?? 0).compareTo(b.estimatedMinutes ?? 0);

    if (result != 0) return energy == 'High' ? -result : result;

    return a.id.compareTo(b.id);
  });

  return ranked;
}

List<Task> workScheduledFor(List<Task> tasks, DateTime date) =>
    tasks.where((task) => task.workDate == taskDate(date)).toList();

int plannedWorkMinutes(Iterable<Task> tasks) =>
    tasks.fold(0, (total, task) => total + (task.estimatedMinutes ?? 30));

typedef FocusBlock = ({
  Task task,
  int earliest,
  int start,
  int duration,
  int end,
  int pause,
});

Iterable<FocusBlock> focusBlocks(DailyPlan? plan, List<Task> tasks) sync* {
  var next = plan?.startMinutes ?? 540;
  for (var i = 0; i < tasks.length; i++) {
    final task = tasks[i];
    final start = plan?.blockStart(task.id, next) ?? next;
    final duration = plan?.duration(task) ?? task.estimatedMinutes ?? 30;
    final end = start + duration;
    final pause = plan?.pause(task.id) ?? 10;
    yield (
      task: task,
      earliest: i == 0 ? 0 : next,
      start: start,
      duration: duration,
      end: end,
      pause: pause,
    );
    next = end + pause;
  }
}

List<Task> dailyTimelineTasks(
  DailyPlan? plan,
  List<Task> tasks,
  DateTime date,
) => [
  ...?plan?.visibleTasks(tasks.where((task) => task.workDate == null).toList()),
  ...workScheduledFor(tasks, date),
];

String planInputs(List<Task> tasks, DateTime date, DailyCheckIn checkIn) {
  final eligible = [
    ...eligiblePlanTasks(
      tasks.where((task) => task.workDate == null).toList(),
      date,
    ),
    ...workScheduledFor(tasks, date).where((task) => !task.isCompleted),
  ]..sort((a, b) => a.id.compareTo(b.id));

  final moods = checkIn.moods.toList()..sort();

  return jsonEncode({
    'checkIn': {...checkIn.toMap(), 'moods': moods},

    'tasks': [
      for (final t in eligible) {'id': t.id, ...t.toMap()},
    ],
  });
}

class DailyPlan {
  DailyPlan({
    required List<String> taskIds,

    required this.generatedAt,

    required this.inputs,

    required this.energy,

    this.startMinutes = 540,

    this.durations = const {},

    this.breaks = const {},

    this.defaultDurations = const [],
    this.starts = const {},
    this.manuallyEdited = false,
  }) : taskIds = List.unmodifiable(taskIds);

  final List<String> taskIds;

  final DateTime generatedAt;

  final String inputs;

  final String energy;

  final int startMinutes;

  final Map<String, int> durations;

  final Map<String, int> breaks;

  final List<String> defaultDurations;
  final Map<String, int> starts;
  final bool manuallyEdited;

  DailyPlan withTiming({int? start, Map<String, int>? pauses}) => DailyPlan(
    taskIds: taskIds.take(5).toList(),
    generatedAt: generatedAt,
    inputs: inputs,

    energy: energy,
    startMinutes: start ?? startMinutes,
    durations: durations,

    breaks: pauses ?? breaks,
    defaultDurations: defaultDurations,
    starts: start == null ? starts : {},
    manuallyEdited: manuallyEdited,
  );

  DailyPlan rearrange(List<Task> tasks, int oldIndex, int newIndex) {
    final visible = visibleTasks(tasks);
    final pauses = [for (final task in visible) pause(task.id)];
    final ids = visible.map((t) => t.id).toList();
    if (newIndex > oldIndex) newIndex--;
    ids.insert(newIndex, ids.removeAt(oldIndex));
    return DailyPlan(
      taskIds: ids,
      generatedAt: generatedAt,
      inputs: inputs,
      energy: energy,
      startMinutes: startMinutes,
      durations: durations,
      defaultDurations: defaultDurations,
      manuallyEdited: true,
      breaks: {for (var i = 0; i < ids.length - 1; i++) ids[i]: pauses[i]},
    );
  }

  DailyPlan editBlock(Task task, int start, int minutes) => DailyPlan(
    taskIds: taskIds.take(5).toList(),
    generatedAt: generatedAt,
    inputs: inputs,
    energy: energy,
    startMinutes: taskIds.first == task.id ? start : startMinutes,
    durations: {...durations, task.id: minutes},
    breaks: breaks,
    defaultDurations: defaultDurations.where((id) => id != task.id).toList(),
    starts: {...starts, task.id: start},
    manuallyEdited: true,
  );

  int blockStart(String id, int earliest) =>
      (starts[id] ?? earliest) > earliest ? starts[id]! : earliest;

  Map<String, dynamic> get weekInfo {
    try {
      final value = jsonDecode(inputs);
      return value is Map<String, dynamic> ? value : {};
    } catch (_) {
      return {};
    }
  }

  int duration(Task task) => durations[task.id] ?? task.estimatedMinutes ?? 30;

  int pause(String id) => breaks[id] ?? 10;

  List<Task> visibleTasks(List<Task> tasks) {
    final byId = {for (final t in tasks) t.id: t};

    return [
      for (final id in taskIds.take(5))
        if (byId[id] != null) byId[id]!,
    ];
  }

  Map<String, dynamic> toMap() => {
    'taskIds': taskIds,

    'generatedAt': Timestamp.fromDate(generatedAt),

    'inputs': inputs,

    'energy': energy,

    'version': 2,

    'startMinutes': startMinutes,
    'durations': durations,
    'breaks': breaks,
    'defaultDurations': defaultDurations,
    'starts': starts,
    'manuallyEdited': manuallyEdited,
  };

  factory DailyPlan.fromMap(Map<String, dynamic> data) => DailyPlan(
    taskIds: (data['taskIds'] as List).cast<String>(),

    generatedAt: (data['generatedAt'] as Timestamp).toDate(),

    inputs: data['inputs'] as String,

    energy: data['energy'] as String,

    startMinutes: data['startMinutes'] as int? ?? 540,

    durations: Map<String, int>.from(data['durations'] as Map? ?? {}),

    breaks: Map<String, int>.from(data['breaks'] as Map? ?? {}),

    defaultDurations: (data['defaultDurations'] as List? ?? []).cast<String>(),
    starts: Map<String, int>.from(data['starts'] as Map? ?? {}),
    manuallyEdited: data['manuallyEdited'] as bool? ?? false,
  );
}

abstract class PlanRepository {
  Future<void> saveWeek(String user, Map<String, DailyPlan> plans) async {
    for (final entry in plans.entries) {
      await save(user, entry.key, entry.value);
    }
  }

  Future<void> saveEdited(
    String user,
    String date,
    DailyPlan plan,
    Task task,
    TaskRepository tasks,
  ) async {
    await tasks.saveTasks(user, [task]);
    await save(user, date, plan);
  }

  Stream<DailyPlan?> watch(String user, String date);

  Future<void> save(String user, String date, DailyPlan plan);
}

class FirestorePlans extends PlanRepository {
  FirestorePlans(this.db);

  final FirebaseFirestore db;

  DocumentReference<Map<String, dynamic>> _doc(String user, String date) =>
      db.collection('users').doc(user).collection('dailyPlans').doc(date);

  @override
  Future<void> saveWeek(String user, Map<String, DailyPlan> plans) async {
    final batch = db.batch();
    for (final entry in plans.entries) {
      batch.set(_doc(user, entry.key), entry.value.toMap());
    }
    await batch.commit().timeout(const Duration(seconds: 20));
  }

  @override
  Future<void> saveEdited(
    String user,
    String date,
    DailyPlan plan,
    Task task,
    TaskRepository tasks,
  ) async {
    final batch = db.batch();
    batch.set(_doc(user, date), plan.toMap());
    batch.update(
      db.collection('users').doc(user).collection('tasks').doc(task.id),
      task.toMap(),
    );
    await batch.commit().timeout(const Duration(seconds: 20));
  }

  @override
  Stream<DailyPlan?> watch(String user, String date) => _doc(user, date)
      .snapshots()
      .map((doc) => doc.exists ? DailyPlan.fromMap(doc.data()!) : null);

  @override
  Future<void> save(String user, String date, DailyPlan plan) =>
      _doc(user, date).set(plan.toMap()).timeout(const Duration(seconds: 20));
}

final planRepositoryProvider = Provider<PlanRepository>(
  (ref) => FirestorePlans(FirebaseFirestore.instance),
);

// Account is part of the key to avoid showing another account's cached plan.

final dailyPlanProvider = StreamProvider.autoDispose
    .family<DailyPlan?, ({String user, String date})>(
      (ref, key) => ref.watch(planRepositoryProvider).watch(key.user, key.date),
    );

class DailyPlanView extends ConsumerStatefulWidget {
  const DailyPlanView({
    super.key,

    required this.date,

    required this.today,

    required this.tasks,

    required this.taskBuilder,
    this.onViewDate,
  });

  final DateTime date;

  final DateTime today;

  final List<Task> tasks;

  final Widget Function(Task) taskBuilder;
  final ValueChanged<DateTime>? onViewDate;

  @override
  ConsumerState<DailyPlanView> createState() => _DailyPlanViewState();
}

class _DailyPlanViewState extends ConsumerState<DailyPlanView> {
  bool _busy = false;

  String? _error;

  List<Task> get _automaticTasks =>
      widget.tasks.where((task) => task.workDate == null).toList();

  Future<void> _changeWorkDate(Task task) async {
    final user = ref.read(taskUserIdProvider);
    if (user == null || _busy) return;
    final repository = ref.read(taskRepositoryProvider);
    final plans = ref.read(planRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    final viewDate = widget.onViewDate;
    final result = await showDialog<({DateTime? date})>(
      context: context,
      builder: (context) => _WorkDateDialog(
        task: task,
        today: widget.today,
        capacityWarning: (date) async {
          final plan = await plans
              .watch(user, checkInDate(date))
              .first
              .timeout(const Duration(seconds: 10));
          final pinned = workScheduledFor(widget.tasks, date);
          final recommended = plan?.visibleTasks(_automaticTasks) ?? [];
          final scheduled = [
            task,
            ...pinned.where((item) => item.id != task.id && !item.isCompleted),
          ];
          final remaining = recommended
              .where((item) => item.id != task.id && !item.isCompleted)
              .toList();
          var end = plan?.startMinutes ?? 540;
          for (final item in remaining) {
            end = plan!.blockStart(item.id, end) + plan.duration(item);
            if (item != remaining.last) end += plan.pause(item.id);
          }
          final breaks = remaining.isEmpty
              ? scheduled.length - 1
              : scheduled.length;
          return scheduled.length + remaining.length > 5 ||
              end + plannedWorkMinutes(scheduled) + breaks * 10 > 1320;
        },
      ),
    );
    if (!mounted ||
        result == null ||
        result.date == task.workDate ||
        ref.read(taskUserIdProvider) != user) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await repository.setWorkDate(user, task, result.date);
      if (!mounted) return;
      final date = result.date;
      final label = date == null
          ? null
          : MaterialLocalizations.of(context).formatMediumDate(date);
      final updated = Task.fromMap(task.id, {
        ...task.toMap(),
        'workDate': date == null ? null : taskDateKey(date),
      });
      messenger.showSnackBar(
        SnackBar(
          persist: false,
          duration: const Duration(seconds: 5),
          content: Row(
            children: [
              Expanded(
                child: Text(
                  label == null ? 'Work date cleared' : 'Moved to $label',
                ),
              ),
              if (date != null && viewDate != null)
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor:
                        Theme.of(context).snackBarTheme.actionTextColor ??
                        Theme.of(context).colorScheme.primary,
                  ),
                  onPressed: () => viewDate(date),
                  child: const Text('View day'),
                ),
            ],
          ),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () async {
              try {
                await repository.setWorkDate(user, updated, task.workDate);
              } catch (_) {
                if (messenger.mounted) {
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Could not undo. The work date may have changed.',
                      ),
                    ),
                  );
                }
              }
            },
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        setState(
          () =>
              _error = 'Could not change the work date. Refresh and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  late int _start =
      ((DateTime.now().hour * 60 + DateTime.now().minute + 14) ~/ 15 * 15)
          .clamp(0, 1439);

  String _clock(int minutes) =>
      '${TimeOfDay(hour: (minutes ~/ 60) % 24, minute: minutes % 60).format(context)}${minutes >= 1440 ? " (+${minutes ~/ 1440}d)" : ""}';

  Future<void> _savePlan(DailyPlan plan) async {
    final user = ref.read(taskUserIdProvider);

    if (_busy || user == null) return;

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await ref
          .read(planRepositoryProvider)
          .save(user, checkInDate(widget.date), plan);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not save changes. Please retry.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickStart(DailyPlan? plan) async {
    final value = plan?.startMinutes ?? _start;

    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: value ~/ 60, minute: value % 60),
    );

    if (!mounted || picked == null) return;

    final minutes = picked.hour * 60 + picked.minute;

    if (plan == null) {
      setState(() => _start = minutes);
    } else {
      await _savePlan(plan.withTiming(start: minutes));
    }
  }

  Future<void> _break(DailyPlan plan, String id) async {
    var input = '${plan.pause(id)}';

    final form = GlobalKey<FormState>();

    final minutes = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Suggested break'),

        content: Form(
          key: form,
          child: TextFormField(
            initialValue: input,
            onChanged: (value) => input = value,
            keyboardType: TextInputType.number,

            decoration: const InputDecoration(labelText: 'Minutes (0 to skip)'),

            validator: (v) {
              final n = int.tryParse(v ?? '');
              return n == null || n < 0 || n > 120
                  ? 'Enter 0–120 minutes'
                  : null;
            },
          ),
        ),

        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),

          TextButton(
            onPressed: () => Navigator.pop(context, 0),
            child: const Text('Skip break'),
          ),

          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) {
                Navigator.pop(context, int.parse(input));
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (mounted && minutes != null) {
      await _savePlan(plan.withTiming(pauses: {...plan.breaks, id: minutes}));
    }
  }

  Future<void> _complete(Task task) async {
    final user = ref.read(taskUserIdProvider);

    if (_busy || user == null) return;

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await ref.read(taskRepositoryProvider).saveTasks(user, [
        Task.fromMap(task.id, {
          ...task.toMap(),
          'isCompleted': !task.isCompleted,
        }),
      ]);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not update task. Please retry.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _editTask(
    DailyPlan plan,
    Task task,
    int start,
    int earliest,
  ) async {
    final user = ref.read(taskUserIdProvider);
    if (user == null || _busy) return;
    final edited = await showDialog<({Task task, int start})>(
      context: context,
      builder: (_) => PlanTaskEditor(
        task: task,
        start: start,
        duration: plan.duration(task),
        earliest: earliest,
      ),
    );
    if (!mounted || edited == null || ref.read(taskUserIdProvider) != user) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(planRepositoryProvider)
          .saveEdited(
            user,
            checkInDate(widget.date),
            plan.editBlock(
              edited.task,
              edited.start,
              edited.task.estimatedMinutes!,
            ),
            edited.task,
            ref.read(taskRepositoryProvider),
          );
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Could not save task and timing. Please retry.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  List<Widget> _timeline(DailyPlan? plan, List<Task> scheduled, bool editable) {
    final tasks = dailyTimelineTasks(plan, widget.tasks, widget.date);
    final automaticCount = tasks.length - scheduled.length;
    final blocks = focusBlocks(plan, tasks).toList();

    final rows = <Widget>[];

    for (var i = 0; i < tasks.length; i++) {
      final (:task, :earliest, :start, :duration, :end, :pause) = blocks[i];
      final editBlock = editable && !_busy && i < automaticCount;
      final usesDefault =
          (plan?.defaultDurations.contains(task.id) ?? false) ||
          (task.estimatedMinutes == null &&
              !(plan?.durations.containsKey(task.id) ?? false));

      final taskRow = _row(
        _clock(start),
        GestureDetector(
          onTap: !editBlock
              ? null
              : () => _editTask(plan!, task, start, earliest),
          child: Container(
            padding: const EdgeInsets.all(14),

            decoration: BoxDecoration(
              color: task.isCompleted ? const Color(0xFFF0EDF7) : Colors.white,

              borderRadius: BorderRadius.circular(20),
              border: const Border(
                left: BorderSide(color: Color(0xFFAB83FF), width: 3),
              ),

              boxShadow: const [
                BoxShadow(
                  color: Color(0x0C302050),
                  blurRadius: 18,
                  offset: Offset(0, 6),
                ),
              ],
            ),

            child: Row(
              children: [
                Draggable<String>(
                  data: task.id,
                  maxSimultaneousDrags: editBlock ? 1 : 0,
                  feedback: Material(
                    elevation: 8,
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        task.title,
                        style: const TextStyle(color: Color(0xFF241B35)),
                      ),
                    ),
                  ),
                  child: Tooltip(
                    message: i < automaticCount
                        ? 'Drag to reorder'
                        : 'Scheduled work',
                    child: Icon(
                      Icons.drag_indicator,
                      color: editable
                          ? const Color(0xFF6226C5)
                          : const Color(0xFF655B7B),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.title,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF211936),
                          decoration: task.isCompleted
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),

                      const SizedBox(height: 4),
                      Text(
                        '${task.subject ?? "Task"} · ${task.difficulty.name}',
                        style: const TextStyle(
                          color: Color(0xFF655B7B),
                          fontSize: 12,
                        ),
                      ),

                      Text(
                        '${formatDuration(duration)}${usesDefault ? " · default" : ""} · until ${_clock(end)}',
                        style: const TextStyle(
                          color: Color(0xFF655B7B),
                          fontSize: 12,
                        ),
                      ),

                      Text(
                        'Due ${MaterialLocalizations.of(context).formatShortDate(task.dueDate)}',
                        style: const TextStyle(
                          color: Color(0xFF655B7B),
                          fontSize: 12,
                        ),
                      ),
                      if (!widget.date.isBefore(widget.today) &&
                          !task.isCompleted)
                        TextButton(
                          onPressed: _busy ? null : () => _changeWorkDate(task),
                          child: const Text('Change work date'),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: task.isCompleted ? 'Undo completion' : 'Mark done',
                  onPressed: _busy || !editable ? null : () => _complete(task),
                  icon: Icon(
                    task.isCompleted
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    color: const Color(0xFF7544E5),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      rows.add(
        DragTarget<String>(
          key: ValueKey('plan-task-${task.id}'),
          onWillAcceptWithDetails: (details) =>
              editBlock && details.data != task.id,
          onAcceptWithDetails: (details) {
            final old = tasks.indexWhere((t) => t.id == details.data);
            if (old >= 0) {
              _savePlan(
                plan!.rearrange(_automaticTasks, old, old < i ? i + 1 : i),
              );
            }
          },
          builder: (context, candidates, rejected) => Container(
            decoration: BoxDecoration(
              border: candidates.isEmpty
                  ? null
                  : Border.all(color: const Color(0xFF7544E5), width: 2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: taskRow,
          ),
        ),
      );

      if (i < tasks.length - 1) {
        rows.add(
          _row(
            _clock(end),
            Material(
              color: const Color(0xFFFFF2F1),
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: !editBlock ? null : () => _break(plan!, task.id),

                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.free_breakfast_outlined,
                        color: Color(0xFFD64E6C),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Suggested break',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF211936),
                              ),
                            ),
                            Text(
                              pause == 0
                                  ? 'Skipped · tap to adjust'
                                  : '$pause min · tap to adjust',
                              style: const TextStyle(
                                color: Color(0xFF655B7B),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.tune,
                        size: 18,
                        color: Color(0xFFD64E6C),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      }
    }

    return rows;
  }

  Widget _row(String time, Widget card) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 64,
          child: Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Text(
              time,
              style: const TextStyle(
                color: Color(0xFF5F526F),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        Expanded(child: card),
      ],
    ),
  );

  Future<void> _generate(DailyCheckIn checkIn, [DailyPlan? previous]) async {
    final user = ref.read(taskUserIdProvider);

    if (_busy || user == null) return;

    if (checkInDate(DateTime.now()) != checkInDate(widget.date)) return;

    if (previous?.manuallyEdited == true) {
      final replace = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Replace your custom plan?'),
          content: const Text(
            'Refresh resets your task order, task start times, and breaks. The plan start time is kept.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Refresh'),
            ),
          ],
        ),
      );
      if (!mounted || replace != true) return;
    }
    setState(() {
      _busy = true;

      _error = null;
    });

    final start = previous?.startMinutes ?? _start;
    final scheduled = workScheduledFor(
      widget.tasks,
      widget.date,
    ).where((task) => !task.isCompleted).toList();
    final recommended = <Task>[];
    var minutes = plannedWorkMinutes(scheduled);
    for (final task in rankPlanTasks(
      _automaticTasks,
      widget.date,
      checkIn.energy,
    )) {
      final count = scheduled.length + recommended.length;
      if (count >= 5) break;
      final duration = task.estimatedMinutes ?? 30;
      if (scheduled.isNotEmpty &&
          start + minutes + duration + count * 10 > 1320) {
        continue;
      }
      recommended.add(task);
      minutes += duration;
    }
    final plan = DailyPlan(
      taskIds: recommended.map((task) => task.id).toList(),

      generatedAt: DateTime.now(),

      inputs: planInputs(widget.tasks, widget.date, checkIn),

      energy: checkIn.energy,

      startMinutes: start,

      defaultDurations: [
        for (final t in recommended)
          if (t.estimatedMinutes == null) t.id,
      ],

      durations: {for (final t in recommended) t.id: t.estimatedMinutes ?? 30},
    );

    try {
      await ref
          .read(planRepositoryProvider)
          .save(user, checkInDate(widget.date), plan);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Could not confirm saving the plan. Check your connection and retry.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(taskUserIdProvider);

    if (user == null) return const SizedBox.shrink();

    final date = checkInDate(widget.date);

    final isToday = widget.date == widget.today;
    final scheduled = workScheduledFor(widget.tasks, widget.date);

    final key = (user: user, date: date);

    final checkIn = ref.watch(checkInProvider(date));

    return ref
        .watch(dailyPlanProvider(key))
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),

          error: (_, _) => TextButton(
            onPressed: () => ref.invalidate(dailyPlanProvider(key)),

            child: const Text('Could not load plan. Retry'),
          ),

          data: (plan) {
            final entry = checkIn.asData?.value;

            final changed =
                plan != null &&
                entry != null &&
                plan.inputs != planInputs(widget.tasks, widget.date, entry);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,

              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Personalized plan',

                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),

                    if (isToday && plan != null)
                      IconButton(
                        tooltip: 'Refresh plan',

                        onPressed:
                            _busy ||
                                entry == null ||
                                checkIn.isLoading ||
                                checkIn.hasError
                            ? null
                            : () => _generate(entry, plan),

                        icon: const Icon(Icons.refresh),
                      ),
                  ],
                ),

                if (isToday && entry != null)
                  TextButton.icon(
                    onPressed: _busy ? null : () => _pickStart(plan),
                    icon: const Icon(Icons.schedule),
                    label: Text(
                      'Start at ${_clock(plan?.startMinutes ?? _start)}',
                    ),
                  ),

                if (isToday && checkIn.isLoading)
                  const LinearProgressIndicator(),

                if (isToday && checkIn.hasError)
                  TextButton(
                    onPressed: () => ref.invalidate(checkInProvider(date)),

                    child: const Text('Could not load check-in. Retry'),
                  ),

                if (isToday &&
                    !checkIn.isLoading &&
                    !checkIn.hasError &&
                    entry == null) ...[
                  const Text('Check in to personalize today’s plan.'),

                  TextButton(
                    onPressed: () => context.go('/check-in'),

                    child: const Text('Check in'),
                  ),
                ],

                if (isToday &&
                    plan == null &&
                    entry != null &&
                    !checkIn.isLoading &&
                    !checkIn.hasError)
                  FilledButton(
                    onPressed: _busy ? null : () => _generate(entry, plan),

                    child: const Text('Generate plan'),
                  ),

                if (!isToday && plan == null && scheduled.isEmpty)
                  const Text(
                    'No saved plan for this day. Use Plan rest of week from today.',
                  ),

                if (_busy) const LinearProgressIndicator(),

                if (_error != null)
                  Text(
                    _error!,

                    style: const TextStyle(color: Color(0xFFB3261E)),
                  ),

                if (plan != null) ...[
                  if (plan.weekInfo['weekly'] == true)
                    const Text('Provisional plan'),

                  if (isToday && changed)
                    const Text('Updates available · refresh to reorder'),
                ],

                if (plan != null || scheduled.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  if ((plan?.visibleTasks(_automaticTasks).isEmpty ?? true) &&
                      scheduled.isEmpty)
                    const Text('No remaining tasks in this plan.'),
                  Text(
                    '${(plan?.visibleTasks(_automaticTasks).length ?? 0) + scheduled.length} FOCUS BLOCKS',
                    style: const TextStyle(
                      color: Color(0xFF5F526F),
                      fontWeight: FontWeight.w700,
                    ),
                  ),

                  const SizedBox(height: 16),

                  ..._timeline(plan, scheduled, isToday),
                ],
              ],
            );
          },
        );
  }
}

class _WorkDateDialog extends StatefulWidget {
  const _WorkDateDialog({
    required this.task,
    required this.today,
    required this.capacityWarning,
  });

  final Task task;
  final DateTime today;
  final Future<bool> Function(DateTime) capacityWarning;

  @override
  State<_WorkDateDialog> createState() => _WorkDateDialogState();
}

class _WorkDateDialogState extends State<_WorkDateDialog> {
  late DateTime? _date = widget.task.workDate;
  String? _capacity;
  bool _checking = false;

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _date == null || _date!.isBefore(widget.today)
          ? widget.today
          : _date!,
      firstDate: widget.today,
      lastDate: DateTime(2100, 12, 31),
    );
    if (!mounted || date == null) return;
    setState(() {
      _date = date;
      _capacity = null;
      _checking = true;
    });
    try {
      if (await widget.capacityWarning(date) && mounted) {
        setState(() => _capacity = 'This day may exceed the planned workload.');
      }
    } catch (_) {
      if (mounted) {
        setState(() => _capacity = 'Could not check this day’s workload.');
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dates = MaterialLocalizations.of(context);
    final date = _date;
    return AlertDialog(
      scrollable: true,
      title: const Text('Change work date'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.task.title),
          Text('Due ${dates.formatFullDate(widget.task.dueDate)}'),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Work date'),
            subtitle: Text(
              date == null ? 'Choose a date' : dates.formatFullDate(date),
            ),
            trailing: const Icon(Icons.calendar_month),
            onTap: _checking ? null : _pickDate,
          ),
          if (date != null && date.isAfter(widget.task.dueDate))
            const Text('This work date is after the deadline.'),
          if (_capacity != null) Text(_capacity!),
          if (_checking) const LinearProgressIndicator(),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        if (widget.task.workDate != null)
          TextButton(
            onPressed: () => Navigator.pop(context, (date: null as DateTime?)),
            child: const Text('Clear work date'),
          ),
        FilledButton(
          onPressed: _checking || date == null || date == widget.task.workDate
              ? null
              : () => Navigator.pop(context, (date: date)),
          child: const Text('Save work date'),
        ),
      ],
    );
  }
}

class PlanTaskEditor extends StatefulWidget {
  const PlanTaskEditor({
    super.key,
    required this.task,
    required this.start,
    required this.duration,
    this.earliest = 0,
  });
  final Task task;
  final int start;
  final int duration;
  final int earliest;
  @override
  State<PlanTaskEditor> createState() => _PlanTaskEditorState();
}

class _PlanTaskEditorState extends State<PlanTaskEditor> {
  final _form = GlobalKey<FormState>();
  late String _title = widget.task.title;
  late String _subject = widget.task.subject ?? '';
  late String _notes = widget.task.notes ?? '';
  late int _duration = widget.duration;
  late int _start = widget.start;
  late DateTime _due = widget.task.dueDate;
  late TaskDifficulty _difficulty = widget.task.difficulty;
  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: const Text('Edit focus task'),
    content: SizedBox(
      width: 440,
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              initialValue: _title,
              maxLength: 200,
              decoration: const InputDecoration(labelText: 'Title'),
              onChanged: (v) => _title = v,
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Enter a title' : null,
            ),
            TextFormField(
              initialValue:
                  '${_start ~/ 60}:${(_start % 60).toString().padLeft(2, '0')}',
              decoration: const InputDecoration(
                labelText: 'Start time (24-hour HH:mm)',
              ),
              validator: (v) {
                final parts = (v ?? '').split(':');
                if (parts.length != 2) return 'Use HH:mm';
                final h = int.tryParse(parts[0]);
                final m = int.tryParse(parts[1]);
                if (h == null ||
                    m == null ||
                    h < 0 ||
                    h > 167 ||
                    m < 0 ||
                    m > 59) {
                  return 'Enter a valid time';
                }
                _start = h * 60 + m;
                if (_start < widget.earliest) {
                  return 'Start must follow the previous task and break';
                }
                if (widget.start < 1440 && _start >= 1440) {
                  return 'Use an hour from 00 to 23';
                }
                return null;
              },
            ),
            TextFormField(
              initialValue: '$_duration',
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Duration (minutes)',
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Enter a duration';
                final error = validateDuration(v);
                if (error == null) _duration = int.parse(v);
                return error;
              },
            ),
            DropdownButtonFormField<TaskDifficulty>(
              initialValue: _difficulty,
              decoration: const InputDecoration(labelText: 'Difficulty'),
              items: [
                for (final d in TaskDifficulty.values)
                  DropdownMenuItem(value: d, child: Text(d.name)),
              ],
              onChanged: (v) => _difficulty = v!,
            ),
            TextFormField(
              initialValue: _subject,
              maxLength: 100,
              decoration: const InputDecoration(labelText: 'Subject'),
              onChanged: (v) => _subject = v,
            ),
            TextFormField(
              initialValue: _notes,
              maxLength: 5000,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Notes'),
              onChanged: (v) => _notes = v,
            ),
            ListTile(
              title: const Text('Deadline'),
              subtitle: Text(
                MaterialLocalizations.of(context).formatFullDate(_due),
              ),
              trailing: const Icon(Icons.calendar_month),
              onTap: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: _due,
                  firstDate: DateTime(2000),
                  lastDate: DateTime(2100, 12, 31),
                );
                if (mounted && date != null) setState(() => _due = date);
              },
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () {
          if (!_form.currentState!.validate()) return;
          Navigator.pop(context, (
            task: Task(
              id: widget.task.id,
              title: _title,
              dueDate: _due,
              workDate: widget.task.workDate,
              subject: _subject,
              notes: _notes,
              difficulty: _difficulty,
              estimatedMinutes: _duration,
              isCompleted: widget.task.isCompleted,
            ),
            start: _start,
          ));
        },
        child: const Text('Save'),
      ),
    ],
  );
}
