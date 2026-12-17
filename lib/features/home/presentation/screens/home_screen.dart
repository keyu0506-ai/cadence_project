import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/design_system/lavendays.dart';
import '../../../../core/widgets/today_widgets.dart';
import '../../../../core/widgets/lavendays_widgets.dart'
    show Button, ButtonVariant;
import '../../../auth/providers/auth_providers.dart';
import '../../../check_in/check_in.dart';
import '../../../schedule/presentation/screens/today_plan_editor.dart'
    show workTime;
import '../../../schedule/today_plan.dart';
import '../../../tasks/task.dart';
import '../../../tasks/presentation/task_details_screen.dart';
import '../../../tasks/tasks_provider.dart';

enum _HomeSection {
  plan('Plan', '/home'),
  deadlines('Deadlines', '/home?section=deadlines'),
  checkIn('Check-in', '/home?section=check-in');

  const _HomeSection(this.label, this.location);
  final String label;
  final String location;
}

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({
    super.key,
    this.showCheckIn = false,
    this.showDeadlines = false,
  });

  final bool showCheckIn;
  final bool showDeadlines;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  late bool _hasOpenedCheckIn = widget.showCheckIn;

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.showCheckIn) _hasOpenedCheckIn = true;
  }

  @override
  Widget build(BuildContext context) {
    final section = widget.showCheckIn
        ? _HomeSection.checkIn
        : widget.showDeadlines
        ? _HomeSection.deadlines
        : _HomeSection.plan;
    return Material(
      color: Lavendays.canvas,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Lavendays.space6,
          Lavendays.space5,
          Lavendays.space6,
          0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _HomeHeader(),
            const SizedBox(height: Lavendays.space4),
            TodayTabs(
              labels: [for (final tab in _HomeSection.values) tab.label],
              selectedIndex: section.index,
              onSelected: (index) =>
                  context.go(_HomeSection.values[index].location),
            ),
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (section != _HomeSection.checkIn)
                    SingleChildScrollView(
                      key: ValueKey(section),
                      padding: const EdgeInsets.symmetric(
                        vertical: Lavendays.space3,
                      ),
                      child: section == _HomeSection.plan
                          ? const _PlanSection()
                          : const _DeadlinesSection(),
                    ),
                  if (_hasOpenedCheckIn)
                    Visibility(
                      key: const ValueKey(_HomeSection.checkIn),
                      visible: widget.showCheckIn,
                      maintainState: true,
                      child: const CheckInScreen(embedded: true),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeHeader extends ConsumerStatefulWidget {
  const _HomeHeader();

  @override
  ConsumerState<_HomeHeader> createState() => _HomeHeaderState();
}

class _HomeHeaderState extends ConsumerState<_HomeHeader>
    with WidgetsBindingObserver {
  late final Timer _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => _refresh());
  }

  void _refresh() => setState(() => _now = DateTime.now());

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  @override
  void dispose() {
    _timer.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final name = ref
        .watch(authStateProvider)
        .asData
        ?.value
        ?.displayName
        ?.trim();
    return TodayHeader(
      now: _now,
      name: name == null || name.isEmpty
          ? null
          : name.split(RegExp(r'\s+')).first,
    );
  }
}

class _PlanSection extends ConsumerWidget {
  const _PlanSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snapshot = ref.watch(todayPlanProvider);
    final initializing = ref.watch(initializeTodayPlanProvider);
    final tasks = ref.watch(tasksProvider);
    if (snapshot.hasError || initializing.hasError || tasks.hasError) {
      return Button(
        label: 'Could not load today’s plan. Retry',
        variant: ButtonVariant.text,
        onPressed: () {
          final user = ref.read(taskUserIdProvider);
          if (user != null) ref.invalidate(userTasksProvider(user));
          retryTodayPlan(ref);
        },
      );
    }
    if (snapshot.isLoading || initializing.isLoading || tasks.isLoading) {
      return const LinearProgressIndicator(
        semanticsLabel: 'Loading today’s plan',
      );
    }

    final plan = snapshot.asData?.value;
    final byId = {
      for (final task in tasks.asData?.value ?? <Task>[]) task.id: task,
    };
    final blocks = [
      for (final block in plan?.blocks ?? const <TodayBlock>[])
        if (byId.containsKey(block.taskId)) block,
    ];
    final totalMinutes = blocks.fold(
      0,
      (total, block) => total + block.duration,
    );
    final now = ref.watch(focusClockProvider).asData?.value ?? DateTime.now();
    final minute = now.hour * 60 + now.minute;
    double progressToNext(int index) {
      final start = blocks[index].start;
      final end = blocks[index + 1].start;
      if (minute < start) return 0;
      if (minute >= end) return 1;
      return (minute + now.second / 60 - start) / (end - start);
    }

    // Blocks are ordered by start, so an active task wins overlapping windows.
    final upNext = blocks.indexWhere(
      (block) =>
          !byId[block.taskId]!.isCompleted &&
          minute >= block.start - 15 &&
          minute < block.end,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (blocks.isEmpty)
          Text('No tasks scheduled for today.', style: todayMetadata)
        else ...[
          Text(
            '${blocks.length} ${blocks.length == 1 ? 'task' : 'tasks'} · ${formatDuration(totalMinutes)}',
            style: todayMetadata,
          ),
          const SizedBox(height: Lavendays.space4),
          for (var index = 0; index < blocks.length; index++)
            _TodayTaskRow(
              key: ValueKey(blocks[index].taskId),
              task: byId[blocks[index].taskId]!,
              block: blocks[index],
              progressToNext: index + 1 < blocks.length
                  ? progressToNext(index)
                  : null,
              featured: index == upNext,
              overdue: byId[blocks[index].taskId]!.dueDate.isBefore(
                taskDate(now),
              ),
            ),
        ],
        if (plan?.attention.isNotEmpty ?? false)
          Text(
            'Some tasks need attention in your schedule.',
            style: todayMetadata,
          ),
      ],
    );
  }
}

class _DeadlinesSection extends ConsumerWidget {
  const _DeadlinesSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dateKey =
        ref.watch(localDateProvider).asData?.value ??
        checkInDate(DateTime.now());
    final today = DateTime.parse('${dateKey}T00:00:00Z');
    return ref
        .watch(tasksProvider)
        .when(
          skipLoadingOnRefresh: false,
          skipLoadingOnReload: false,
          loading: () =>
              const LinearProgressIndicator(semanticsLabel: 'Loading tasks'),
          error: (_, _) => Button(
            label: 'Could not load tasks. Retry',
            variant: ButtonVariant.text,
            onPressed: () {
              final userId = ref.read(taskUserIdProvider);
              if (userId != null) ref.invalidate(userTasksProvider(userId));
            },
          ),
          data: (allTasks) {
            final tasks =
                allTasks.where((task) => _dueDay(task).isAfter(today)).toList()
                  ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
            if (tasks.isEmpty) {
              return Text('No upcoming deadlines', style: todayMetadata);
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('${tasks.length} coming up', style: todayMetadata),
                const SizedBox(height: Lavendays.space4),
                TodayPaper(
                  child: Column(
                    children: [
                      for (var index = 0; index < tasks.length; index++) ...[
                        if (index > 0) const Divider(),
                        TodayDeadlineRow(
                          date: tasks[index].dueDate,
                          title: tasks[index].title,
                          metadata: [
                            if (tasks[index].subject != null)
                              tasks[index].subject!,
                            _difficultyLabel(tasks[index].difficulty),
                          ].join(' · '),
                          daysAway: _dueDay(
                            tasks[index],
                          ).difference(today).inDays,
                          onTap: () => openTaskDetails(context, tasks[index]),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            );
          },
        );
  }
}

DateTime _dueDay(Task task) =>
    DateTime.utc(task.dueDate.year, task.dueDate.month, task.dueDate.day);

String _difficultyLabel(TaskDifficulty difficulty) => switch (difficulty) {
  TaskDifficulty.easy => 'Easy',
  TaskDifficulty.medium => 'Medium',
  TaskDifficulty.difficult => 'Difficult',
};

class _TodayTaskRow extends ConsumerStatefulWidget {
  const _TodayTaskRow({
    super.key,
    required this.task,
    required this.block,
    required this.featured,
    required this.overdue,
    required this.progressToNext,
  });

  final Task task;
  final TodayBlock block;
  final bool featured;
  final bool overdue;
  final double? progressToNext;

  @override
  ConsumerState<_TodayTaskRow> createState() => _TodayTaskRowState();
}

class _TodayTaskRowState extends ConsumerState<_TodayTaskRow> {
  bool _updating = false;

  Future<void> _toggleComplete() async {
    final owner = ref.read(taskUserIdProvider);
    if (owner == null || _updating) return;
    final task = widget.task;
    setState(() => _updating = true);
    try {
      await ref
          .read(taskRepositoryProvider)
          .setCompletion(owner, task.id, !task.isCompleted);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not update completion. Please retry.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _updating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final task = widget.task;
    final canUpdate = ref.watch(taskUserIdProvider) != null && !_updating;
    return TodayTimelineCard(
      time: workTime(context, widget.block.start),
      title: task.title,
      subject: task.subject ?? 'General',
      duration: formatDuration(widget.block.duration),
      difficulty: switch (task.difficulty) {
        TaskDifficulty.easy => 'Easy',
        TaskDifficulty.medium => 'Medium',
        TaskDifficulty.difficult => 'Difficult',
      },
      overdue: widget.overdue,
      completed: task.isCompleted,
      highlighted: widget.featured,
      progressToNext: widget.progressToNext,
      onOpen: () => openTaskDetails(context, task),
      onToggle: canUpdate ? _toggleComplete : null,
    );
  }
}
