import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system/lavendays.dart';
import '../../../core/widgets/lavendays_widgets.dart'
    show Button, ButtonVariant;
import '../../../core/widgets/today_widgets.dart';
import '../../../core/widgets/task_detail_widgets.dart';
import '../../schedule/presentation/screens/today_plan_editor.dart'
    show workTime;
import '../../schedule/today_plan.dart' show TodayBlock;
import '../task.dart';
import '../task_details_writer.dart';
import '../tasks_provider.dart';

void openTaskDetails(BuildContext context, Task task) {
  Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(builder: (_) => TaskDetailsScreen(taskId: task.id)),
  );
}

String _difficulty(TaskDifficulty value) => switch (value) {
  TaskDifficulty.easy => 'Easy',
  TaskDifficulty.medium => 'Medium',
  TaskDifficulty.difficult => 'Difficult',
};

String _workRange(BuildContext context, TodayBlock block) {
  var start = workTime(context, block.start);
  final end = workTime(context, block.end);
  final labels = MaterialLocalizations.of(context);
  for (final period in [
    labels.anteMeridiemAbbreviation,
    labels.postMeridiemAbbreviation,
  ]) {
    if (period.isNotEmpty && start.endsWith(period) && end.endsWith(period)) {
      start = start.substring(0, start.length - period.length).trimRight();
      break;
    }
  }
  return '$start–$end';
}

class TaskDetailsScreen extends ConsumerWidget {
  const TaskDetailsScreen({super.key, required this.taskId});

  final String taskId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(tasksProvider)
        .when(
          loading: () =>
              const Scaffold(body: Center(child: CircularProgressIndicator())),
          error: (_, _) => Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Could not load this task.')),
          ),
          data: (tasks) {
            final task = tasks.where((task) => task.id == taskId).firstOrNull;
            if (task == null) {
              return Scaffold(
                appBar: AppBar(),
                body: const Center(child: Text('Task unavailable.')),
              );
            }
            final work = ref.watch(taskWorkSessionProvider(task));
            final session = work.asData?.value;
            final dueToday = task.dueDate == taskDate(DateTime.now());
            final duration = session?.block.duration ?? task.estimatedMinutes;
            final owner = ref.watch(taskUserIdProvider);
            return TaskDetailPage(
              header: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const BackButton(),
                  TextButton.icon(
                    label: const Text('Edit'),
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: owner == null || !work.hasValue
                        ? null
                        : () async {
                            final deleted = await Navigator.of(context)
                                .push<bool>(
                                  MaterialPageRoute(
                                    builder: (_) => _TaskEditor(
                                      task: task,
                                      owner: owner,
                                      session: session,
                                    ),
                                  ),
                                );
                            if (context.mounted && deleted == true)
                              Navigator.of(context).pop();
                          },
                  ),
                ],
              ),
              footer: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (session != null) ...[
                    Text(
                      '${formatDuration(session.block.duration)} session',
                      textAlign: TextAlign.center,
                      style: todayMetadata,
                    ),
                    const SizedBox(height: Lavendays.space2),
                  ],
                  const Button(label: 'Start focus'),
                ],
              ),
              children: [
                if (task.subject != null)
                  Text(task.subject!, style: todayMetadata),
                const SizedBox(height: Lavendays.space2),
                Text(task.title, style: Lavendays.taskDetailTitle),
                const SizedBox(height: Lavendays.space3),
                Wrap(
                  spacing: Lavendays.space3,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TaskDifficultyBars(count: task.difficulty.index + 1),
                        const SizedBox(width: Lavendays.space1),
                        Text(
                          _difficulty(task.difficulty),
                          style: Lavendays.label,
                        ),
                      ],
                    ),
                    if (duration != null)
                      Chip(
                        label: Text(formatDuration(duration)),
                        backgroundColor: Lavendays.selection,
                      ),
                  ],
                ),
                const SizedBox(height: Lavendays.space6),
                const Divider(),
                const SizedBox(height: Lavendays.space4),
                TaskDetailDates(
                  work: TaskDetailDateColumn(
                    icon: Icons.work_outline_rounded,
                    label: 'Work',
                    date: session?.date,
                    text: work.isLoading
                        ? 'Loading…'
                        : work.hasError
                        ? 'Work session unavailable'
                        : session == null
                        ? 'Unscheduled'
                        : _workRange(context, session.block),
                  ),
                  due: TaskDetailDateColumn(
                    icon: Icons.schedule_rounded,
                    label: 'Due',
                    date: task.dueDate,
                    text: dueToday ? 'Today' : null,
                    emphasized: dueToday,
                  ),
                ),
                if (task.notes != null) ...[
                  const SizedBox(height: Lavendays.space6),
                  Text(task.notes!, style: Lavendays.body),
                ],
              ],
            );
          },
        );
  }
}

class _TaskEditor extends ConsumerStatefulWidget {
  const _TaskEditor({
    required this.task,
    required this.owner,
    required this.session,
  });

  final Task task;
  final String owner;
  final TaskWorkSession? session;

  @override
  ConsumerState<_TaskEditor> createState() => _TaskEditorState();
}

class _TaskEditorState extends ConsumerState<_TaskEditor> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.task.title);
  late final _subject = TextEditingController(text: widget.task.subject);
  late final _notes = TextEditingController(text: widget.task.notes);
  late final _duration = TextEditingController(
    text: (widget.session?.block.duration ?? widget.task.estimatedMinutes)
        ?.toString(),
  );
  late var _difficultyValue = widget.task.difficulty;
  late var _due = widget.task.dueDate;
  late DateTime? _workDate = widget.session?.date ?? widget.task.workDate;
  late int? _start = widget.session?.block.start;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final controller in [_title, _subject, _notes, _duration]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    final duration = int.tryParse(_duration.text.trim());
    if (_start != null && (_workDate == null || duration == null)) {
      setState(
        () => _error = 'Choose a work date and duration for the start time.',
      );
      return;
    }
    if (ref.read(taskUserIdProvider) != widget.owner) return;
    final unchangedWorkDate =
        _workDate == (widget.session?.date ?? widget.task.workDate);
    final edited = Task(
      id: widget.task.id,
      title: _title.text,
      subject: _subject.text,
      notes: _notes.text,
      difficulty: _difficultyValue,
      dueDate: _due,
      workDate: unchangedWorkDate ? widget.task.workDate : _workDate,
      estimatedMinutes: duration == widget.session?.block.duration
          ? widget.task.estimatedMinutes
          : duration,
    );
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(taskDetailsWriterProvider)
          .save(
            widget.owner,
            widget.task,
            edited,
            previous: widget.session,
            workDate: _workDate,
            start: _start,
            duration: duration,
          );
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (mounted)
        setState(
          () => _error = error is StateError
              ? error.message.toString()
              : 'Could not save the task. Please retry.',
        );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete task?'),
        content: Text(widget.task.title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete task'),
          ),
        ],
      ),
    );
    if (!mounted ||
        confirmed != true ||
        _busy ||
        ref.read(taskUserIdProvider) != widget.owner)
      return;
    setState(() => _busy = true);
    try {
      await ref
          .read(taskRepositoryProvider)
          .deleteTask(widget.owner, widget.task.id);
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted)
        setState(() => _error = 'Could not delete the task. Please retry.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickDate({required bool due}) async {
    final initial = (due ? _due : _workDate) ?? taskDate(DateTime.now());
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(initial.year - 20),
      lastDate: DateTime(initial.year + 20),
    );
    if (!mounted || date == null) return;
    setState(() {
      if (due) {
        _due = date;
      } else {
        _workDate = date;
      }
    });
  }

  Future<void> _pickStart() async {
    final start = _start ?? 600;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: start ~/ 60, minute: start % 60),
    );
    if (mounted && time != null)
      setState(() => _start = time.hour * 60 + time.minute);
  }

  @override
  Widget build(BuildContext context) {
    final dates = MaterialLocalizations.of(context);
    return PopScope(
      canPop: !_busy,
      child: Form(
        key: _form,
        child: TaskDetailPage(
          header: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Button(
                label: 'Cancel',
                variant: ButtonVariant.text,
                onPressed: _busy ? null : () => Navigator.pop(context),
              ),
              const Flexible(
                child: Text('Edit task', style: Lavendays.section),
              ),
              Button(label: 'Save', loading: _busy, onPressed: _save),
            ],
          ),
          footer: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Button(
                label: 'Move to backlog',
                variant: ButtonVariant.secondary,
              ),
              const SizedBox(height: Lavendays.space2),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Lavendays.errorInk,
                  backgroundColor: Lavendays.errorSurface,
                  side: const BorderSide(color: Lavendays.errorInk),
                ),
                icon: const Icon(Icons.delete_outline),
                label: const Text('Delete task'),
                onPressed: _busy ? null : _delete,
              ),
            ],
          ),
          children: [
            if (_error != null) ...[
              Semantics(
                liveRegion: true,
                child: Text(
                  _error!,
                  style: Lavendays.body.copyWith(color: Lavendays.errorInk),
                ),
              ),
              const SizedBox(height: Lavendays.space3),
            ],
            const Text('Task', style: Lavendays.label),
            const SizedBox(height: Lavendays.space2),
            TextFormField(
              controller: _title,
              enabled: !_busy,
              decoration: const InputDecoration(labelText: 'Name'),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Add a task name.'
                  : null,
            ),
            const SizedBox(height: Lavendays.space3),
            TaskEditorFieldPair(
              first: TextFormField(
                controller: _subject,
                enabled: !_busy,
                decoration: const InputDecoration(labelText: 'Subject'),
              ),
              second: DropdownButtonFormField<TaskDifficulty>(
                initialValue: _difficultyValue,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Difficulty'),
                items: [
                  for (final difficulty in TaskDifficulty.values)
                    DropdownMenuItem(
                      value: difficulty,
                      child: Text(_difficulty(difficulty)),
                    ),
                ],
                onChanged: _busy
                    ? null
                    : (value) {
                        if (value != null)
                          setState(() => _difficultyValue = value);
                      },
              ),
            ),
            const SizedBox(height: Lavendays.space6),
            const Text('Notes', style: Lavendays.label),
            const SizedBox(height: Lavendays.space2),
            TextFormField(
              controller: _notes,
              enabled: !_busy,
              minLines: 2,
              maxLines: 5,
              decoration: const InputDecoration(
                hintText: 'Add notes for this task',
              ),
            ),
            const SizedBox(height: Lavendays.space6),
            const Text('Schedule', style: Lavendays.label),
            const SizedBox(height: Lavendays.space2),
            TaskEditorFieldPair(
              first: TaskScheduleField(
                label: 'Work date',
                value: _workDate == null
                    ? 'Unscheduled'
                    : dates.formatShortDate(_workDate!),
                icon: Icons.work_outline_rounded,
                onTap: _busy ? null : () => _pickDate(due: false),
                onClear: _busy || _workDate == null
                    ? null
                    : () => setState(() {
                        _workDate = null;
                        _start = null;
                      }),
              ),
              second: TaskScheduleField(
                label: 'Start',
                value: _start == null
                    ? 'No start time'
                    : workTime(context, _start!),
                onTap: _busy ? null : _pickStart,
                onClear: _busy || _start == null
                    ? null
                    : () => setState(() => _start = null),
              ),
            ),
            const SizedBox(height: Lavendays.space3),
            TaskEditorFieldPair(
              first: TextFormField(
                controller: _duration,
                enabled: !_busy,
                keyboardType: TextInputType.number,
                validator: validateDuration,
                decoration: const InputDecoration(
                  labelText: 'Duration',
                  suffixText: 'min',
                ),
              ),
              second: TaskScheduleField(
                label: 'Due',
                value: dates.formatShortDate(_due),
                icon: Icons.schedule_rounded,
                onTap: _busy ? null : () => _pickDate(due: true),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
