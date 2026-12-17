import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../schedule/today_plan.dart';
import 'task.dart';
import 'tasks_provider.dart';

typedef TaskWorkSession = ({DateTime date, TodayBlock block});

final taskDetailsWriterProvider = Provider<TaskDetailsWriter>(
  (ref) => FirestoreTaskDetailsWriter(FirebaseFirestore.instance),
);

abstract interface class TaskDetailsWriter {
  Future<void> save(
    String owner,
    Task original,
    Task edited, {
    required TaskWorkSession? previous,
    required DateTime? workDate,
    required int? start,
    required int? duration,
  });
}

class FirestoreTaskDetailsWriter implements TaskDetailsWriter {
  FirestoreTaskDetailsWriter(this._db);

  final FirebaseFirestore _db;

  @override
  Future<void> save(
    String owner,
    Task original,
    Task edited, {
    required TaskWorkSession? previous,
    required DateTime? workDate,
    required int? start,
    required int? duration,
  }) {
    final user = _db.collection('users').doc(owner);
    final task = user.collection('tasks').doc(original.id);
    final oldDate = previous == null ? null : taskDateKey(previous.date);
    if (start != null && (workDate == null || duration == null)) {
      throw StateError('Choose a work date and duration for the start time.');
    }
    final newDate = start == null ? null : taskDateKey(workDate!);
    final scheduleChanged =
        oldDate != newDate ||
        previous?.block.start != start ||
        (start != null && previous?.block.duration != duration);
    final changedFields = edited.toMap()..remove('isCompleted');
    final originalFields = original.toMap()..remove('isCompleted');
    if (edited.workDate == null && original.workDate != null) {
      changedFields['workDate'] = FieldValue.delete();
    }
    changedFields.removeWhere((field, value) => originalFields[field] == value);
    if (changedFields.isEmpty && !scheduleChanged) return Future.value();

    return _db.runTransaction<void>((transaction) async {
      final current = (await transaction.get(task)).data();
      if (current == null) throw StateError('This task was deleted.');
      final currentFields = Task.fromMap(original.id, current).toMap();
      if (changedFields.keys.any(
        (key) => currentFields[key] != originalFields[key],
      )) {
        throw StateError(
          'This task changed. Reopen it to edit the latest details.',
        );
      }

      if (scheduleChanged) {
        final collection = user.collection('todayPlans');
        final dates = {
          if (oldDate != null) oldDate,
          if (newDate != null) newDate,
        };
        final plans = <String, TodayPlan?>{};
        for (final date in dates) {
          final data = (await transaction.get(collection.doc(date))).data();
          plans[date] = data == null ? null : TodayPlan.fromMap(data);
        }
        if (oldDate != null) {
          final savedBlock = taskBlock(plans[oldDate], original.id);
          if (savedBlock?.start != previous!.block.start ||
              savedBlock?.duration != previous.block.duration) {
            throw StateError(
              'This work session changed. Reopen the task to edit it.',
            );
          }
        }
        for (final date in dates) {
          final plan = plans[date] ?? TodayPlan();
          final blocks = plan.blocks
              .where((block) => block.taskId != original.id)
              .toList();
          if (date == newDate) {
            if (date != oldDate && taskBlock(plan, original.id) != null) {
              throw StateError(
                'This task already has a work session on that date.',
              );
            }
            final block = TodayBlock(
              original.id,
              start!,
              duration!,
              manual: true,
            );
            if (blocks.length >= maxTodayTasks ||
                !fitsToday(block, blocks, plan.windowEnd)) {
              throw StateError(
                'Choose an available time in the work window with a $planBreak-minute break between tasks.',
              );
            }
            blocks.add(block);
          }
          final attention = plan.attention.where((id) => id != original.id);
          final updated = plans[date] == null
              ? TodayPlan(blocks: blocks)
              : plan.edit(blocks: blocks, attention: attention);
          transaction.set(collection.doc(date), updated.toMap());
        }
      }
      if (changedFields.isNotEmpty) transaction.update(task, changedFields);
    });
  }
}

TodayBlock? taskBlock(TodayPlan? plan, String taskId) {
  for (final block in plan?.blocks ?? const <TodayBlock>[]) {
    if (block.taskId == taskId) return block;
  }
  return null;
}

final taskWorkSessionProvider = Provider.autoDispose
    .family<AsyncValue<TaskWorkSession?>, Task>((ref, task) {
      final owner = ref.watch(taskUserIdProvider);
      if (owner == null) return const AsyncData(null);
      final today = ref.watch(todayPlanKeyProvider);
      final workDate = task.workDate;
      final dates = {
        if (workDate != null) taskDateKey(workDate): workDate,
        if (today != null) today.date: DateTime.parse(today.date),
      };
      for (final entry in dates.entries) {
        final plan = ref.watch(
          savedTodayPlanProvider((user: owner, date: entry.key)),
        );
        if (plan.hasError) return AsyncError(plan.error!, plan.stackTrace!);
        if (plan.isLoading) return const AsyncLoading();
        final block = taskBlock(plan.asData?.value, task.id);
        if (block != null) return AsyncData((date: entry.value, block: block));
      }
      return const AsyncData(null);
    });
