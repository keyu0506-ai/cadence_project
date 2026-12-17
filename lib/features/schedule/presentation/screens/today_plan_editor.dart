import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../check_in/check_in.dart';
import '../../../tasks/task.dart';
import '../../../tasks/tasks_provider.dart';
import '../../today_plan.dart';

String workTime(BuildContext context, int minute) => minute == midnight
    ? 'Midnight'
    : TimeOfDay(hour: minute ~/ 60, minute: minute % 60).format(context);

class TodayPlanEditor extends ConsumerWidget {
  const TodayPlanEditor({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(todayPlanProvider);
    final initializing = ref.watch(initializeTodayPlanProvider);
    final key = ref.watch(todayPlanKeyProvider);
    final tasks = ref.watch(tasksProvider).asData?.value;
    if (plan.hasError ||
        (plan.asData?.value == null && initializing.hasError)) {
      return TextButton(
        onPressed: () => retryTodayPlan(ref),
        child: const Text('Could not load today’s plan. Retry'),
      );
    }
    final value = plan.asData?.value;
    if (value == null || tasks == null || key == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final byId = {for (final task in tasks) task.id: task};
    return _PlanControls(
      key: ValueKey(key),
      planKey: key,
      plan: value.withAvailableTasks(byId),
      tasks: byId,
    );
  }
}

class _PlanControls extends ConsumerStatefulWidget {
  const _PlanControls({
    super.key,
    required this.planKey,
    required this.plan,
    required this.tasks,
  });

  final TodayPlanKey planKey;
  final TodayPlan plan;
  final Map<String, Task> tasks;

  @override
  ConsumerState<_PlanControls> createState() => _PlanControlsState();
}

class _PlanControlsState extends ConsumerState<_PlanControls> {
  bool _saving = false;
  String? _error;

  Future<void> _save(TodayPlan plan) async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await _saveTodayPlan(ref, widget.planKey, plan);
    } catch (_) {
      if (mounted) {
        setState(
          () =>
              _error = 'Could not save. Review the latest plan and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _edit({Task? task, TodayBlock? block}) async {
    final plan = widget.plan;
    final result = await showDialog<TodayPlan>(
      context: context,
      builder: (_) => _TimingDialog(plan: plan, task: task, block: block),
    );
    if (mounted && result != null) await _save(result);
  }

  @override
  Widget build(BuildContext context) {
    final plan = widget.plan;
    final checkIn = ref
        .watch(checkInProvider(widget.planKey.date))
        .asData
        ?.value;
    final blocks = plan.blocks;
    final attention = plan.attention.map((id) => widget.tasks[id]!).toList();
    final atCapacity = blocks.length >= maxTodayTasks;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              '${blocks.length} of $maxTodayTasks tasks · ${formatDuration(blocks.fold<int>(0, (sum, block) => sum + block.duration))}',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            TextButton.icon(
              onPressed: _saving ? null : () => context.push('/backlog'),
              icon: const Icon(Icons.inbox_outlined),
              label: const Text('Backlog'),
            ),
          ],
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Work window'),
          subtitle: Text(
            '${workTime(context, workdayStart)} – ${workTime(context, plan.windowEnd)}',
          ),
          trailing: IconButton(
            tooltip: 'Edit window end',
            icon: const Icon(Icons.edit_outlined),
            onPressed: _saving ? null : () => _edit(),
          ),
        ),
        if (checkIn?.wakeMinutes == null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: () => context.go('/check-in'),
              child: const Text('Check in for better timing'),
            ),
          )
        else
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: _saving || blocks.isEmpty
                  ? null
                  : () => _save(
                      plan.edit(
                        blocks: retimeForFocus(
                          plan,
                          widget.tasks,
                          checkIn!,
                          nextWorkMinute(DateTime.now()),
                        ),
                      ),
                    ),
              child: const Text('Update timing from check-in'),
            ),
          ),
        if (blocks.isEmpty) const Text('No tasks scheduled yet.'),
        for (final (index, block) in blocks.indexed)
          _TimelineTask(
            block: block,
            task: widget.tasks[block.taskId]!,
            first: index == 0,
            last: index == blocks.length - 1,
            onEdit: _saving
                ? null
                : () => _edit(task: widget.tasks[block.taskId], block: block),
            onUnschedule: _saving
                ? null
                : () => _save(
                    plan.edit(
                      blocks: blocks.where(
                        (other) => other.taskId != block.taskId,
                      ),
                    ),
                  ),
          ),
        if (_error != null)
          Text(
            _error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        if (attention.isNotEmpty) ...[
          const SizedBox(height: 24),
          Text(
            'Tasks that need attention',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 4),
          Text(
            atCapacity
                ? 'Unschedule a task to make room in today’s plan.'
                : 'These tasks need more time or a different slot.',
          ),
          for (final task in attention)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text('${task.estimatedMinutes ?? 30} min estimated'),
                    Wrap(
                      children: [
                        TextButton(
                          onPressed: _saving || atCapacity
                              ? null
                              : () => _edit(task: task),
                          child: const Text('Fit into today'),
                        ),
                        TextButton(
                          onPressed: _saving
                              ? null
                              : () => _save(
                                  plan.edit(
                                    attention: plan.attention.where(
                                      (id) => id != task.id,
                                    ),
                                  ),
                                ),
                          child: const Text('Move to backlog'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }
}

class _TimelineTask extends StatelessWidget {
  const _TimelineTask({
    required this.block,
    required this.task,
    required this.first,
    required this.last,
    required this.onEdit,
    required this.onUnschedule,
  });

  final TodayBlock block;
  final Task task;
  final bool first;
  final bool last;
  final VoidCallback? onEdit;
  final VoidCallback? onUnschedule;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 82,
            child: Stack(
              children: [
                Positioned(
                  top: first ? 21 : 0,
                  bottom: last ? null : 0,
                  height: last ? (first ? 0 : 21) : null,
                  right: 7,
                  width: 2,
                  child: ColoredBox(color: colors.outlineVariant),
                ),
                Positioned(
                  top: 16,
                  right: 3,
                  child: Icon(Icons.circle, size: 10, color: colors.primary),
                ),
                Positioned(
                  top: 12,
                  left: 0,
                  right: 19,
                  child: Text(
                    workTime(context, block.start),
                    textAlign: TextAlign.end,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                margin: EdgeInsets.zero,
                color: colors.surfaceContainerLow,
                child: ListTile(
                  contentPadding: const EdgeInsetsDirectional.only(
                    start: 12,
                    end: 4,
                  ),
                  title: Text(
                    task.title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      decoration: task.isCompleted
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  subtitle: Text(
                    [
                      if (task.subject != null) task.subject!,
                      formatDuration(block.duration),
                    ].join(' · '),
                  ),
                  onTap: onEdit,
                  trailing: IconButton(
                    icon: const Icon(Icons.event_busy_outlined),
                    tooltip: 'Unschedule ${task.title}',
                    onPressed: onUnschedule,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _saveTodayPlan(WidgetRef ref, TodayPlanKey key, TodayPlan plan) {
  if (checkInDate(DateTime.now()) != key.date ||
      ref.read(todayPlanKeyProvider) != key) {
    throw StateError('The day or account changed.');
  }
  return ref.read(todayPlanRepositoryProvider).save(key, plan);
}

class _TimingDialog extends StatefulWidget {
  const _TimingDialog({required this.plan, this.task, this.block});

  final TodayPlan plan;
  final Task? task;
  final TodayBlock? block;

  @override
  State<_TimingDialog> createState() => _TimingDialogState();
}

class _TimingDialogState extends State<_TimingDialog> {
  final _form = GlobalKey<FormState>();
  late final _duration = TextEditingController(
    text: '${widget.block?.duration ?? widget.task?.estimatedMinutes ?? 30}',
  );
  late int _end = widget.plan.windowEnd;
  late int _start =
      widget.block?.start ??
      firstWorkSlot(
        widget.plan.blocks,
        nextWorkMinute(DateTime.now()),
        int.parse(_duration.text),
        midnight,
      ) ??
      nextWorkMinute(DateTime.now()).clamp(workdayStart, midnight - 1).toInt();
  String? _error;

  @override
  void dispose() {
    _duration.dispose();
    super.dispose();
  }

  Future<void> _pickTime(bool end) async {
    final value = end ? _end : _start;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: (value ~/ 60) % 24, minute: value % 60),
    );
    if (picked == null || !mounted) return;
    final minute = picked.hour * 60 + picked.minute;
    setState(() {
      if (end) {
        _end = minute == 0 ? midnight : minute;
      } else {
        _start = minute;
      }
      _error = null;
    });
  }

  void _apply() {
    if (!_form.currentState!.validate()) return;
    if (_end <= workdayStart) {
      setState(() => _error = 'Choose an end time after 9 AM.');
      return;
    }
    final task = widget.task;
    final others = widget.plan.blocks.where(
      (block) => block.taskId != task?.id,
    );
    final blocks = others.where((block) => block.end <= _end).toList();
    final attention = {
      ...widget.plan.attention,
      for (final block in others)
        if (block.end > _end) block.taskId,
    };
    if (task != null) {
      if (blocks.length >= maxTodayTasks) {
        setState(
          () => _error = 'Unschedule a task to make room in today’s plan.',
        );
        return;
      }
      final block = TodayBlock(
        task.id,
        _start,
        int.parse(_duration.text),
        manual: true,
      );
      if (!fitsToday(block, blocks, _end)) {
        setState(
          () => _error =
              'Choose a slot inside the work window with a $planBreak-minute break between tasks.',
        );
        return;
      }
      blocks.add(block);
      attention.remove(task.id);
    }
    Navigator.pop(
      context,
      widget.plan.edit(windowEnd: _end, blocks: blocks, attention: attention),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.task?.title ?? 'Edit work window'),
    content: Form(
      key: _form,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OutlinedButton(
              onPressed: () => _pickTime(true),
              child: Text('Window ends at ${workTime(context, _end)}'),
            ),
            TextButton(
              onPressed: () => setState(() {
                _end = midnight;
                _error = null;
              }),
              child: const Text('End at midnight'),
            ),
            if (widget.task != null) ...[
              OutlinedButton(
                onPressed: () => _pickTime(false),
                child: Text('Task starts at ${workTime(context, _start)}'),
              ),
              TextFormField(
                controller: _duration,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Planned duration in minutes',
                ),
                validator: (text) {
                  final value = int.tryParse(text ?? '');
                  return value == null ||
                          value < 1 ||
                          value > midnight - workdayStart
                      ? 'Enter a duration from 1 to 900 minutes.'
                      : null;
                },
              ),
            ],
            if (widget.plan.blocks.any(
              (block) => block.taskId != widget.task?.id && block.end > _end,
            ))
              const Text('Blocks beyond the new end time will need attention.'),
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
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
      FilledButton(onPressed: _apply, child: const Text('Save timing')),
    ],
  );
}

class BacklogScreen extends ConsumerStatefulWidget {
  const BacklogScreen({super.key});

  @override
  ConsumerState<BacklogScreen> createState() => _BacklogScreenState();
}

class _BacklogScreenState extends ConsumerState<BacklogScreen> {
  String _query = '';
  TaskDifficulty? _difficulty;
  bool _latestFirst = false;
  bool _saving = false;

  Future<void> _add(Task task, TodayPlan plan, TodayPlanKey key) async {
    final duration = task.estimatedMinutes ?? 30;
    final start = firstWorkSlot(
      plan.blocks,
      nextWorkMinute(DateTime.now()),
      duration,
      plan.windowEnd,
    );
    setState(() => _saving = true);
    try {
      await _saveTodayPlan(
        ref,
        key,
        plan.edit(
          blocks: start == null
              ? null
              : [...plan.blocks, TodayBlock(task.id, start, duration)],
          attention: start == null ? [...plan.attention, task.id] : null,
        ),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              start == null
                  ? 'Moved to Tasks that need attention in Schedule.'
                  : 'Added to today’s plan.',
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not update today’s plan. Try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(tasksProvider);
    final currentPlan = ref.watch(todayPlanProvider);
    final initializing = ref.watch(initializeTodayPlanProvider);
    final allTasks = data.asData?.value ?? const <Task>[];
    final plan = currentPlan.asData?.value?.withAvailableTasks({
      for (final task in allTasks) task.id: task,
    });
    final key = ref.watch(todayPlanKeyProvider);
    final atCapacity = (plan?.blocks.length ?? 0) >= maxTodayTasks;
    final excluded = {
      ...?plan?.blocks.map((block) => block.taskId),
      ...?plan?.attention,
    };
    final tasks =
        allTasks
            .where(
              (task) =>
                  !task.isCompleted &&
                  !excluded.contains(task.id) &&
                  (_difficulty == null || task.difficulty == _difficulty) &&
                  task.title.toLowerCase().contains(_query),
            )
            .toList()
          ..sort((a, b) {
            final deadline = a.dueDate.compareTo(b.dueDate);
            return deadline == 0
                ? a.title.compareTo(b.title)
                : _latestFirst
                ? -deadline
                : deadline;
          });

    return Scaffold(
      appBar: AppBar(title: const Text('Backlog')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              decoration: const InputDecoration(
                labelText: 'Search tasks',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (text) =>
                  setState(() => _query = text.trim().toLowerCase()),
            ),
            Wrap(
              spacing: 16,
              children: [
                DropdownButton<TaskDifficulty?>(
                  value: _difficulty,
                  hint: const Text('All difficulties'),
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text('All difficulties'),
                    ),
                    for (final level in TaskDifficulty.values)
                      DropdownMenuItem(
                        value: level,
                        child: Text(_difficultyName(level)),
                      ),
                  ],
                  onChanged: (level) => setState(() => _difficulty = level),
                ),
                TextButton.icon(
                  onPressed: () => setState(() => _latestFirst = !_latestFirst),
                  icon: const Icon(Icons.sort),
                  label: Text(
                    _latestFirst ? 'Latest deadline' : 'Earliest deadline',
                  ),
                ),
              ],
            ),
            if (data.hasError || currentPlan.hasError || initializing.hasError)
              TextButton(
                onPressed: () {
                  if (key != null) ref.invalidate(userTasksProvider(key.user));
                  retryTodayPlan(ref);
                },
                child: const Text('Could not load backlog. Retry'),
              )
            else if (data.isLoading ||
                currentPlan.isLoading ||
                initializing.isLoading)
              const LinearProgressIndicator()
            else if (tasks.isEmpty)
              const Text('No tasks match.'),
            if (atCapacity && tasks.isNotEmpty)
              const Text(
                'Today’s plan is full. Unschedule a task to make room.',
              ),
            for (final task in tasks)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(task.title),
                subtitle: Text(
                  '${MaterialLocalizations.of(context).formatShortDate(task.dueDate)} · ${_difficultyName(task.difficulty)}',
                ),
                trailing: IconButton(
                  tooltip: 'Add ${task.title} to today',
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed:
                      _saving || atCapacity || plan == null || key == null
                      ? null
                      : () => _add(task, plan, key),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

String _difficultyName(TaskDifficulty difficulty) => switch (difficulty) {
  TaskDifficulty.easy => 'Easy',
  TaskDifficulty.medium => 'Medium',
  TaskDifficulty.difficult => 'Hard',
};
