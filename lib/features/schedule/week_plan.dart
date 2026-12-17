import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../check_in/check_in.dart';
import '../tasks/task.dart';
import '../tasks/tasks_provider.dart';
import 'daily_plan.dart';

class WeekPlanResult {
  WeekPlanResult(this.plans, this.unassigned);
  final Map<String, DailyPlan> plans;
  final List<Task> unassigned;
}

WeekPlanResult buildRemainingWeek({
  required DateTime today,
  required List<Task> tasks,
  required DailyCheckIn checkIn,
}) {
  const start = 9 * 60;
  const end = 22 * 60;
  final dates = [
    for (var i = 0; i <= 7 - today.weekday; i++)
      DateTime(today.year, today.month, today.day + i),
  ];
  final assigned = [for (final _ in dates) <Task>[]];
  final unique = {for (final task in tasks) task.id: task}.values.toList();
  final scheduled = [
    for (final date in dates)
      workScheduledFor(unique, date).where((task) => !task.isCompleted),
  ];
  final work = scheduled.map(plannedWorkMinutes).toList();
  final unassigned = <Task>[];
  final ranked = rankPlanTasks(
    unique.where((task) => task.workDate == null).toList(),
    today,
    checkIn.energy,
    includeAll: true,
  );
  for (final task in ranked) {
    final duration = task.estimatedMinutes ?? 30;
    final candidates = [
      for (var i = 0; i < dates.length; i++)
        if (assigned[i].length + scheduled[i].length < 5 &&
            start +
                    work[i] +
                    duration +
                    (assigned[i].length + scheduled[i].length) * 10 <=
                end)
          i,
    ];
    if (candidates.isEmpty) {
      unassigned.add(task);
      continue;
    }
    final onTime = candidates
        .where((i) => !dates[i].isAfter(task.dueDate))
        .toList();
    final choices = onTime.isNotEmpty ? onTime : candidates;
    if (!task.dueDate.isAfter(taskDate(today))) {
      choices
          .sort(); // Urgent and overdue work gets the earliest available day.
    } else {
      choices.sort((a, b) {
        final load = work[a].compareTo(work[b]);
        if (load != 0) return load;
        final count = (assigned[a].length + scheduled[a].length).compareTo(
          assigned[b].length + scheduled[b].length,
        );
        return count != 0 ? count : a.compareTo(b);
      });
    }
    final day = choices.first;
    assigned[day].add(task);
    work[day] += duration;
  }
  final plans = <String, DailyPlan>{};
  for (var i = 0; i < dates.length; i++) {
    final selected = assigned[i];
    plans[checkInDate(dates[i])] = DailyPlan(
      taskIds: selected.map((t) => t.id).toList(),
      generatedAt: DateTime.now(),
      energy: checkIn.energy,
      startMinutes: start,
      durations: {for (final t in selected) t.id: t.estimatedMinutes ?? 30},
      defaultDurations: [
        for (final t in selected)
          if (t.estimatedMinutes == null) t.id,
      ],
      inputs: jsonEncode({
        'weekly': true,
        'sourceDate': checkInDate(today),
        'checkIn': checkIn.toMap(),
        if (i == 0)
          'unscheduled': [
            for (final t in unassigned)
              {
                'id': t.id,
                'title': t.title,
                'reason': (t.estimatedMinutes ?? 30) > end - start
                    ? 'Longer than the 9 AM–10 PM window'
                    : 'No remaining space this week',
              },
          ],
      }),
    );
  }
  return WeekPlanResult(plans, unassigned);
}

class WeekPlanButton extends ConsumerStatefulWidget {
  const WeekPlanButton({super.key, required this.today, required this.tasks});
  final DateTime today;
  final List<Task> tasks;
  @override
  ConsumerState<WeekPlanButton> createState() => _WeekPlanButtonState();
}

class _WeekPlanButtonState extends ConsumerState<WeekPlanButton> {
  bool _busy = false;
  String? _message;
  Future<void> _plan(DailyCheckIn checkIn) async {
    final user = ref.read(taskUserIdProvider);
    if (_busy || user == null) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final repo = ref.read(planRepositoryProvider);
      final result = buildRemainingWeek(
        today: widget.today,
        tasks: widget.tasks,
        checkIn: checkIn,
      );
      if (!mounted || ref.read(taskUserIdProvider) != user) return;
      if (checkInDate(DateTime.now()) != checkInDate(widget.today)) {
        setState(() => _message = 'The day changed. Open today and try again.');
        return;
      }
      await repo.saveWeek(user, result.plans);
      if (mounted) {
        setState(() => _message = 'Weekly plan saved, including today.');
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _message =
              'Could not save the weekly plan. Check your connection and retry.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final checkIn = ref.watch(checkInProvider(checkInDate(widget.today)));
    final entry = checkIn.asData?.value;
    final user = ref.watch(taskUserIdProvider);
    final plan = user == null
        ? null
        : ref
              .watch(
                dailyPlanProvider((
                  user: user,
                  date: checkInDate(widget.today),
                )),
              )
              .asData
              ?.value;
    final pending = (plan?.weekInfo['unscheduled'] as List? ?? [])
        .where(
          (item) =>
              widget.tasks.any((t) => t.id == item['id'] && !t.isCompleted),
        )
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          icon: const Icon(Icons.date_range),
          label: Text(
            _busy ? 'Preparing weekly plan…' : 'Plan rest of the week',
          ),
          onPressed:
              _busy || checkIn.isLoading || checkIn.hasError || entry == null
              ? null
              : () => _plan(entry),
        ),
        if (!checkIn.isLoading && !checkIn.hasError && entry == null)
          const Text('Check in today to plan the rest of your week.'),
        if (_message != null) Text(_message!),
        if (pending.isNotEmpty) ...[
          Text(
            '${pending.length} tasks unscheduled',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          for (final item in pending)
            Text('${item['title']} — ${item['reason']}'),
        ],
      ],
    );
  }
}
