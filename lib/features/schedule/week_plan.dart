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
  required Set<String> reservedToday,
  required int workLimitMinutes,
}) {
  if (workLimitMinutes < 1 || workLimitMinutes > 1440) {
    throw ArgumentError('Daily limit must be 1–1440 minutes');
  }
  final sunday = DateTime(
    today.year,
    today.month,
    today.day + 7 - today.weekday,
  );
  final remaining = rankPlanTasks(tasks, today, checkIn.energy)
      .where((t) => !reservedToday.contains(t.id) && !t.dueDate.isAfter(sunday))
      .toList();
  final plans = <String, DailyPlan>{};
  for (var offset = 1; offset <= 7 - today.weekday; offset++) {
    final date = DateTime(today.year, today.month, today.day + offset);
    final selected = <Task>[];
    var work = 0;
    for (final task in remaining) {
      final duration = task.estimatedMinutes ?? 30;
      if (task.dueDate.isBefore(date) ||
          selected.length == 5 ||
          work + duration > workLimitMinutes ||
          540 + work + duration + selected.length * 10 > 1440) {
        continue;
      }
      selected.add(task);
      work += duration;
    }
    remaining.removeWhere((task) => selected.any((t) => t.id == task.id));
    plans[checkInDate(date)] = DailyPlan(
      taskIds: selected.map((t) => t.id).toList(),
      generatedAt: DateTime.now(),
      energy: checkIn.energy,
      startMinutes: 540,
      durations: {
        for (final task in selected) task.id: task.estimatedMinutes ?? 30,
      },
      defaultDurations: [
        for (final task in selected)
          if (task.estimatedMinutes == null) task.id,
      ],
      inputs: jsonEncode({
        'weekly': true,
        'sourceDate': checkInDate(today),
        'workLimitMinutes': workLimitMinutes,
        'checkIn': checkIn.toMap(),
      }),
    );
  }
  return WeekPlanResult(plans, remaining);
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
    final form = GlobalKey<FormState>();
    var limit = '';
    final minutes = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Plan rest of week'),
        content: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Keep today unchanged. Plan tomorrow through Sunday with up to five tasks per day, starting at 9 AM. Breaks do not count toward your work limit.',
              ),
              TextFormField(
                key: const ValueKey('weekly-limit'),
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Daily work limit (minutes)',
                ),
                onChanged: (value) => limit = value,
                validator: (value) {
                  final n = int.tryParse(value ?? '');
                  return n == null || n < 1 || n > 1440
                      ? 'Enter 1–1440 minutes'
                      : null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) {
                Navigator.pop(context, int.parse(limit));
              }
            },
            child: const Text('Preview'),
          ),
        ],
      ),
    );
    if (!mounted || minutes == null || ref.read(taskUserIdProvider) != user) {
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final repo = ref.read(planRepositoryProvider);
      final todayPlan = await repo
          .watch(user, checkInDate(widget.today))
          .first
          .timeout(const Duration(seconds: 20));
      if (!mounted || ref.read(taskUserIdProvider) != user) return;
      final result = buildRemainingWeek(
        today: widget.today,
        tasks: widget.tasks,
        checkIn: checkIn,
        reservedToday: todayPlan?.taskIds.toSet() ?? {},
        workLimitMinutes: minutes,
      );
      final accepted = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: const Text('Review weekly plan'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Saving replaces existing plans from tomorrow through Sunday, including manual changes. Today stays unchanged.',
              ),
              const SizedBox(height: 12),
              for (final entry in result.plans.entries)
                Text(
                  '${entry.key}: ${entry.value.taskIds.length} tasks · ${entry.value.durations.values.fold<int>(0, (a, b) => a + b)} min work',
                ),
              if (result.unassigned.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Text(
                  'Not assigned: deadline already passed, or no space within the limits. These tasks remain in your calendar.',
                ),
                for (final task in result.unassigned) Text('• ${task.title}'),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Save weekly plan'),
            ),
          ],
        ),
      );
      if (!mounted ||
          accepted != true ||
          ref.read(taskUserIdProvider) != user) {
        return;
      }
      if (checkInDate(DateTime.now()) != checkInDate(widget.today)) {
        setState(() => _message = 'The day changed. Open today and try again.');
        return;
      }
      await repo.saveWeek(user, result.plans);
      if (mounted) {
        setState(
          () => _message = 'Weekly plan saved. Select a future day to view it.',
        );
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
    if (widget.today.weekday == DateTime.sunday) {
      return const Text(
        'No remaining days this week. Today’s plan stays unchanged.',
      );
    }
    final checkIn = ref.watch(checkInProvider(checkInDate(widget.today)));
    final entry = checkIn.asData?.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          icon: const Icon(Icons.date_range),
          label: Text(_busy ? 'Preparing weekly plan…' : 'Plan rest of week'),
          onPressed:
              _busy || checkIn.isLoading || checkIn.hasError || entry == null
              ? null
              : () => _plan(entry),
        ),
        if (!checkIn.isLoading && !checkIn.hasError && entry == null)
          const Text('Check in today to plan the rest of your week.'),
        if (_message != null) Text(_message!),
      ],
    );
  }
}
