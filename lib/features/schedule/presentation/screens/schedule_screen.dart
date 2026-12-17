import '../../../../app/cadence_theme.dart';
import '../../../../shared/widgets/lavendays_date_option.dart';

import '../../daily_plan.dart';
import 'today_plan_editor.dart';
import '../../../check_in/check_in.dart';
import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../tasks/task.dart';
import '../../../tasks/tasks_provider.dart';

int compareCalendarTasks(Task a, Task b) {
  if (a.isCompleted != b.isCompleted) return a.isCompleted ? 1 : -1;
  final titleOrder = a.title.compareTo(b.title);
  return titleOrder != 0 ? titleOrder : a.id.compareTo(b.id);
}

List<DateTime> smartPlanDates(DateTime today) => [
  for (var i = 0; i < 7; i++) DateTime(today.year, today.month, today.day + i),
];
Color difficultyColor(TaskDifficulty level) => switch (level) {
  TaskDifficulty.easy => const Color(0xFFD7F5DF),
  TaskDifficulty.medium => const Color(0xFFFFEFA3),
  TaskDifficulty.difficult => const Color(0xFFFFD6AE),
};

class ScheduleScreen extends ConsumerStatefulWidget {
  const ScheduleScreen({super.key, this.showPlan, this.planDate});

  final bool? showPlan;
  final DateTime? planDate;
  @override
  ConsumerState<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends ConsumerState<ScheduleScreen>
    with WidgetsBindingObserver {
  DateTime _today = taskDate(DateTime.now());
  late DateTime _month = DateTime(_today.year, _today.month);
  late DateTime _day = _routeDay;
  bool _selectedSmart = false;
  bool get _smart => widget.showPlan ?? _selectedSmart;
  DateTime get _routeDay {
    final date = widget.planDate;
    return date == null ||
            date.isBefore(_today) ||
            date.isAfter(DateTime(2100, 12, 31))
        ? _today
        : taskDate(date);
  }

  void _selectPlanDate(DateTime date) {
    setState(() => _day = date);
    if (widget.showPlan != null) {
      context.go(
        date == _today
            ? '/schedule?view=plan'
            : '/schedule?view=plan&date=${checkInDate(date)}',
      );
    }
  }

  @override
  void didUpdateWidget(covariant ScheduleScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.showPlan == true &&
        (oldWidget.showPlan != true || widget.planDate != oldWidget.planDate)) {
      _day = _routeDay;
    }
  }

  late final Timer _timer;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => _refreshDate());
  }

  void _refreshDate() {
    final now = taskDate(DateTime.now());
    if (now == _today) return;
    setState(() {
      if (_day.isBefore(now)) _day = now;
      _today = now;
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refreshDate();
  }

  @override
  void dispose() {
    _timer.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(tasksProvider);
    return Theme(
      data: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF7544E5),
          brightness: Brightness.light,
        ),
      ),
      child: Builder(
        builder: (context) => Material(
          textStyle: Theme.of(
            context,
          ).textTheme.bodyMedium!.copyWith(color: const Color(0xFF241B35)),
          color: const Color(0xFFF7F5FF),
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
            children: [
              const Text(
                'Schedule',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF17112F),
                ),
              ),
              const SizedBox(height: 16),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(
                    value: false,
                    label: Text('Calendar'),
                    icon: Icon(Icons.calendar_month),
                  ),
                  ButtonSegment(
                    value: true,
                    label: Text('Smart Plan'),
                    icon: Icon(Icons.auto_awesome),
                  ),
                ],
                selected: {_smart},
                onSelectionChanged: (value) {
                  final smart = value.single;
                  setState(() {
                    _selectedSmart = smart;
                    if (smart) _day = _today;
                  });
                  if (widget.showPlan != null) {
                    context.go(smart ? '/schedule' : '/schedule?view=calendar');
                  }
                },
              ),
              const SizedBox(height: 16),
              if (ref.watch(taskUserIdProvider) == null)
                const Text('Sign in to view and manage your tasks.')
              else
                data.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (_, _) => Column(
                    children: [
                      const Text('Could not load tasks.'),
                      TextButton(
                        onPressed: () => ref.invalidate(
                          userTasksProvider(ref.read(taskUserIdProvider)!),
                        ),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                  data: (tasks) =>
                      _smart ? _smartView(tasks) : _calendar(context, tasks),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _calendar(BuildContext context, List<Task> tasks) {
    const ink = Color(0xFF241B35);
    const purple = Color(0xFF6226C5);
    const line = Color(0xFFDED9E7);
    final first = DateTime(_month.year, _month.month);
    final count = DateTime(_month.year, _month.month + 1, 0).day;
    final offset = first.weekday - 1;
    final cells = ((offset + count) / 7).ceil() * 7;
    return DefaultTextStyle.merge(
      style: const TextStyle(color: ink),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  MaterialLocalizations.of(context).formatMonthYear(_month),
                  style: const TextStyle(
                    color: ink,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Previous month',
                color: ink,
                onPressed: () => setState(
                  () => _month = DateTime(_month.year, _month.month - 1),
                ),
                icon: const Icon(Icons.chevron_left),
              ),
              IconButton(
                tooltip: 'Next month',
                color: ink,
                onPressed: () => setState(
                  () => _month = DateTime(_month.year, _month.month + 1),
                ),
                icon: const Icon(Icons.chevron_right),
              ),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: purple),
                onPressed: () => setState(
                  () => _month = DateTime(_today.year, _today.month),
                ),
                child: const Text('Today'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final day in ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
                Expanded(
                  child: Center(
                    child: Text(
                      day,
                      style: const TextStyle(
                        color: Color(0xFF51465F),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(border: Border.all(color: line)),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
                final cellWidth = constraints.maxWidth / 7;
                final wide = cellWidth >= 124 * scale;
                final previews = wide ? 3 : 2;
                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: cells,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    mainAxisExtent: wide
                        ? cellWidth
                        : max(cellWidth, 104 * scale),
                  ),
                  itemBuilder: (context, index) {
                    final date = DateTime(
                      _month.year,
                      _month.month,
                      index - offset + 1,
                    );
                    final inMonth = date.month == _month.month;
                    final today = date == _today;
                    final due = tasks.where((t) => t.dueDate == date).toList()
                      ..sort(compareCalendarTasks);
                    return Material(
                      color: inMonth ? Colors.white : const Color(0xFFF4F2F7),
                      child: InkWell(
                        key: ValueKey(
                          'day-${date.year}-${date.month}-${date.day}',
                        ),
                        onTap: () => showDialog<void>(
                          context: context,
                          builder: (_) => due.isEmpty
                              ? TaskEditor(date: date)
                              : _DayTasks(date: date),
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                            border: Border(
                              right: index % 7 == 6
                                  ? BorderSide.none
                                  : const BorderSide(color: line),
                              bottom: index >= cells - 7
                                  ? BorderSide.none
                                  : const BorderSide(color: line),
                            ),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 2,
                            vertical: 4,
                          ),
                          child: LayoutBuilder(
                            builder: (context, bounds) {
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Center(
                                    child: Container(
                                      width: 24 * scale,
                                      height: 24 * scale,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: today
                                            ? purple
                                            : Colors.transparent,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Text(
                                        '${date.day}',
                                        style: TextStyle(
                                          color: today
                                              ? Colors.white
                                              : inMonth
                                              ? ink
                                              : const Color(0xFF6A6174),
                                          fontWeight: today
                                              ? FontWeight.bold
                                              : FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ),
                                  for (final task in due.take(previews))
                                    Padding(
                                      padding: const EdgeInsets.only(top: 3),
                                      child: Tooltip(
                                        message:
                                            '${task.title} - ${task.difficulty.name}',
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 3,
                                            horizontal: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: difficultyColor(
                                              task.difficulty,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              3,
                                            ),
                                          ),
                                          child: Text(
                                            task.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w500,
                                              color: task.isCompleted
                                                  ? const Color(0xFF655B70)
                                                  : ink,
                                              decoration: task.isCompleted
                                                  ? TextDecoration.lineThrough
                                                  : null,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  if (due.length > previews)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 3),
                                      child: Text(
                                        '+${due.length - previews} more',
                                        maxLines: 1,
                                        style: const TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                          color: purple,
                                        ),
                                      ),
                                    ),
                                ],
                              );
                            },
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _smartView(List<Task> tasks) {
    final dates = smartPlanDates(_today);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (_day != _today)
              TextButton(
                onPressed: () => _selectPlanDate(_today),
                child: const Text('Today'),
              ),
            IconButton(
              tooltip: 'Choose Smart Plan day',
              icon: const Icon(Icons.calendar_month),
              onPressed: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: _day,
                  firstDate: _today,
                  lastDate: DateTime(2100, 12, 31),
                );
                if (mounted && date != null) _selectPlanDate(date);
              },
            ),
          ],
        ),
        Wrap(
          spacing: CadenceSpacing.xs,
          runSpacing: CadenceSpacing.xs,
          children: [
            for (var i = 0; i < dates.length; i++)
              LavendaysDateOption(
                tapKey: ValueKey('smart-day-$i'),
                date: dates[i],
                selected: _day == dates[i],
                onTap: () => _selectPlanDate(dates[i]),
              ),
          ],
        ),
        if (_day != _today) FocusCurve(date: _day),
        const SizedBox(height: 20),
        Text(
          MaterialLocalizations.of(context).formatFullDate(_day),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        if (_day == _today) ...[
          const TodayPlanEditor(),
          FocusCurve(date: _day),
        ] else
          DailyPlanView(
            key: ValueKey(
              '${ref.watch(taskUserIdProvider)}-${checkInDate(_day)}',
            ),
            date: _day,
            today: _today,
            tasks: tasks,
            onViewDate: (date) {
              if (mounted && _smart && !date.isBefore(_today)) {
                _selectPlanDate(date);
              }
            },
            taskBuilder: (task) =>
                _TaskTile(key: ValueKey(task.id), task: task),
          ),
      ],
    );
  }
}

class _TaskTile extends ConsumerStatefulWidget {
  const _TaskTile({super.key, required this.task});
  final Task task;
  @override
  ConsumerState<_TaskTile> createState() => _TaskTileState();
}

class _TaskTileState extends ConsumerState<_TaskTile> {
  bool _deleting = false;
  String? _error;
  Task get task => widget.task;
  Future<void> _toggleComplete() async {
    final owner = ref.read(taskUserIdProvider);
    if (_deleting || owner == null) return;
    setState(() {
      _deleting = true;
      _error = null;
    });
    try {
      await ref.read(taskRepositoryProvider).saveTasks(owner, [
        Task.fromMap(task.id, {
          ...task.toMap(),
          'isCompleted': !task.isCompleted,
        }),
      ]);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not update completion. Please retry.');
      }
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  Future<void> _delete() async {
    if (_deleting) return;
    final owner = ref.read(taskUserIdProvider);
    if (owner == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete task?'),
        content: Text('Delete "${task.title}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (!mounted ||
        confirmed != true ||
        ref.read(taskUserIdProvider) != owner) {
      return;
    }
    setState(() {
      _deleting = true;
      _error = null;
    });
    try {
      await ref.read(taskRepositoryProvider).deleteTask(owner, task.id);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not confirm deletion. Please retry.');
      }
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Card(
        child: ListTile(
          title: Text(
            task.title,
            style: TextStyle(
              color: task.isCompleted
                  ? const Color(0xFF655B70)
                  : const Color(0xFF241B35),
              decoration: task.isCompleted ? TextDecoration.lineThrough : null,
            ),
          ),
          subtitle: Text(
            [
              if (task.subject != null) task.subject!,
              task.difficulty.name,
              formatDuration(task.estimatedMinutes),
              'Due ${MaterialLocalizations.of(context).formatShortDate(task.dueDate)}',
            ].join(' · '),
          ),
          leading: IconButton(
            tooltip: task.isCompleted ? 'Undo completion' : 'Mark done',
            onPressed: _deleting ? null : _toggleComplete,
            icon: Icon(
              task.isCompleted
                  ? Icons.check_circle
                  : Icons.radio_button_unchecked,
              color: const Color(0xFF6226C5),
            ),
          ),
          trailing: IconButton(
            tooltip: 'Delete task',
            onPressed: _deleting ? null : _delete,
            icon: _deleting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.delete_outline, color: Color(0xFFB3261E)),
          ),
          onTap: _deleting
              ? null
              : () => showDialog<void>(
                  context: context,
                  builder: (_) => TaskEditor(date: task.dueDate, task: task),
                ),
        ),
      ),
      if (_error != null)
        Text(_error!, style: const TextStyle(color: Color(0xFFB3261E))),
    ],
  );
}

class _DayTasks extends ConsumerWidget {
  const _DayTasks({required this.date});
  final DateTime date;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(tasksProvider);
    return AlertDialog(
      scrollable: true,
      title: Text(MaterialLocalizations.of(context).formatFullDate(date)),
      content: SizedBox(
        width: 440,
        child: tasks.when(
          loading: () => const CircularProgressIndicator(),
          error: (_, _) => const Text('Could not load tasks. Close and retry.'),
          data: (all) {
            final due = all.where((t) => t.dueDate == date).toList()
              ..sort(compareCalendarTasks);
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (due.isEmpty) const Text('No tasks due.'),
                for (final task in due)
                  _TaskTile(key: ValueKey(task.id), task: task),
              ],
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
        FilledButton(
          onPressed: ref.watch(taskUserIdProvider) == null
              ? null
              : () => showDialog<void>(
                  context: context,
                  builder: (_) => TaskEditor(date: date),
                ),
          child: const Text('Add task'),
        ),
      ],
    );
  }
}

class TaskEditor extends ConsumerStatefulWidget {
  const TaskEditor({super.key, required this.date, this.task});
  final DateTime date;
  final Task? task;
  @override
  ConsumerState<TaskEditor> createState() => _TaskEditorState();
}

class _TaskEditorState extends ConsumerState<TaskEditor> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _title = TextEditingController(
    text: widget.task?.title,
  );
  late final TextEditingController _subject = TextEditingController(
    text: widget.task?.subject,
  );
  late final TextEditingController _notes = TextEditingController(
    text: widget.task?.notes,
  );
  late final TextEditingController _duration = TextEditingController(
    text: widget.task?.estimatedMinutes?.toString(),
  );
  late DateTime _date = widget.date;
  late DateTime? _workDate = widget.task?.workDate;
  late TaskDifficulty _difficulty =
      widget.task?.difficulty ?? TaskDifficulty.medium;
  late final String _id =
      widget.task?.id ??
      '${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(0x7fffffff)}';
  late final String? _owner;
  @override
  void initState() {
    super.initState();
    _owner = ref.read(taskUserIdProvider);
  }

  bool _busy = false;
  String? _error;
  @override
  void dispose() {
    _title.dispose();
    _subject.dispose();
    _notes.dispose();
    _duration.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    if (_owner == null || ref.read(taskUserIdProvider) != _owner) {
      setState(
        () =>
            _error = 'Your account changed. Close this form and sign in again.',
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final repository = ref.read(taskRepositoryProvider);
      await repository.saveTasks(_owner, [
        Task(
          id: _id,
          title: _title.text,
          dueDate: _date,
          workDate: _workDate,
          subject: _subject.text,
          notes: _notes.text,
          difficulty: _difficulty,
          estimatedMinutes: int.tryParse(_duration.text.trim()),
          isCompleted: widget.task?.isCompleted ?? false,
        ),
      ]);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Could not confirm saving. Check your connection and retry.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: AlertDialog(
      scrollable: true,
      title: Text(widget.task == null ? 'Add task' : 'Task details'),
      content: SizedBox(
        width: 440,
        child: AbsorbPointer(
          absorbing: _busy,
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _title,
                  maxLength: 200,
                  decoration: const InputDecoration(
                    labelText: 'Title (required)',
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter a task title'
                      : null,
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Deadline (required)'),
                  subtitle: Text(
                    MaterialLocalizations.of(context).formatFullDate(_date),
                  ),
                  trailing: const Icon(Icons.calendar_month),
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: _date,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100, 12, 31),
                    );
                    if (mounted && date != null) setState(() => _date = date);
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Work date (optional)'),
                  subtitle: Text(
                    _workDate == null
                        ? 'Let Smart Plan choose'
                        : MaterialLocalizations.of(
                            context,
                          ).formatFullDate(_workDate!),
                  ),
                  trailing: _workDate == null
                      ? const Icon(Icons.calendar_month)
                      : IconButton(
                          tooltip: 'Clear work date',
                          onPressed: () => setState(() => _workDate = null),
                          icon: const Icon(Icons.clear),
                        ),
                  onTap: () async {
                    final today = taskDate(DateTime.now());
                    final date = await showDatePicker(
                      context: context,
                      initialDate:
                          _workDate == null || _workDate!.isBefore(today)
                          ? today
                          : _workDate!,
                      firstDate: today,
                      lastDate: DateTime(2100, 12, 31),
                    );
                    if (mounted && date != null) {
                      setState(() => _workDate = date);
                    }
                  },
                ),
                if (_workDate?.isAfter(_date) ?? false)
                  const Text('This work date is after the deadline.'),
                TextFormField(
                  controller: _subject,
                  maxLength: 100,
                  decoration: const InputDecoration(
                    labelText: 'Subject (optional)',
                  ),
                ),
                DropdownButtonFormField<TaskDifficulty>(
                  initialValue: _difficulty,
                  decoration: const InputDecoration(labelText: 'Difficulty'),
                  items: [
                    for (final level in TaskDifficulty.values)
                      DropdownMenuItem(value: level, child: Text(level.name)),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _difficulty = value);
                  },
                ),
                TextFormField(
                  controller: _notes,
                  maxLength: 5000,
                  minLines: 2,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: 'Notes (optional)',
                  ),
                ),
                TextFormField(
                  controller: _duration,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Estimated duration (minutes)',
                  ),
                  validator: validateDuration,
                ),
                if (_error != null)
                  Text(_error!, style: const TextStyle(color: Colors.red)),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: Text(_busy ? 'Saving…' : 'Save'),
        ),
      ],
    ),
  );
}
