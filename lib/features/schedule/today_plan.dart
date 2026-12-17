import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../check_in/check_in.dart';
import '../tasks/task.dart';
import '../tasks/tasks_provider.dart';
import 'daily_plan.dart';

const workdayStart = 9 * 60;
const defaultWorkdayEnd = 21 * 60;
const midnight = 24 * 60;
const planBreak = 30;
const maxTodayTasks = 5;

typedef TodayPlanKey = ({String user, String date});

class TodayBlock {
  const TodayBlock(
    this.taskId,
    this.start,
    this.duration, {
    this.manual = false,
  });

  final String taskId;
  final int start;
  final int duration;
  final bool manual;

  int get end => start + duration;

  Map<String, Object> toMap() => {
    'taskId': taskId,
    'start': start,
    'duration': duration,
    'manual': manual,
  };

  factory TodayBlock.fromMap(Map<String, dynamic> map) => TodayBlock(
    map['taskId'] as String,
    map['start'] as int,
    map['duration'] as int,
    manual: map['manual'] as bool,
  );
}

class TodayPlan {
  TodayPlan({
    this.revision = 0,
    this.windowEnd = defaultWorkdayEnd,
    Iterable<TodayBlock> blocks = const [],
    Iterable<String> attention = const [],
  }) : blocks = List.unmodifiable(
         blocks.toList()..sort((a, b) => a.start.compareTo(b.start)),
       ),
       attention = List.unmodifiable(attention);

  final int revision;
  final int windowEnd;
  final List<TodayBlock> blocks;
  final List<String> attention;

  TodayPlan withAvailableTasks(Map<String, Task> tasks) => TodayPlan(
    revision: revision,
    windowEnd: windowEnd,
    blocks: blocks.where((block) => tasks.containsKey(block.taskId)),
    attention: attention.where((id) => tasks[id]?.isCompleted == false),
  );

  TodayPlan edit({
    int? windowEnd,
    Iterable<TodayBlock>? blocks,
    Iterable<String>? attention,
  }) => TodayPlan(
    revision: revision + 1,
    windowEnd: windowEnd ?? this.windowEnd,
    blocks: blocks ?? this.blocks,
    attention: attention ?? this.attention,
  );

  Map<String, Object?> toMap() => {
    'revision': revision,
    'windowEnd': windowEnd,
    'blocks': blocks.map((block) => block.toMap()).toList(),
    'attention': attention,
    // Older clients and the deployed rules still expect this field.
    'confirmed': blocks.map((block) => block.toMap()).toList(),
  };

  factory TodayPlan.fromMap(Map<String, dynamic> map) {
    List<TodayBlock> decode(List raw) => [
      for (final block in raw)
        TodayBlock.fromMap(Map<String, dynamic>.from(block as Map)),
    ];
    final windowEnd = map['windowEnd'] as int;
    final attention = (map['attention'] as List).cast<String>().toSet();
    final blocks = _spaceExistingBlocks(
      decode(map['blocks'] as List),
      windowEnd,
      attention,
    );
    return TodayPlan(
      revision: map['revision'] as int,
      windowEnd: windowEnd,
      blocks: blocks,
      attention: attention,
    );
  }
}

List<TodayBlock> _spaceExistingBlocks(
  List<TodayBlock> previous,
  int windowEnd,
  Set<String> attention,
) {
  previous.sort((a, b) => a.start.compareTo(b.start));
  final blocks = <TodayBlock>[];
  var earliest = workdayStart;
  for (final block in previous) {
    final adjusted = TodayBlock(
      block.taskId,
      math.max(earliest, block.start),
      block.duration,
      manual: block.manual,
    );
    if (blocks.length < maxTodayTasks && adjusted.end <= windowEnd) {
      blocks.add(adjusted);
      attention.remove(block.taskId);
      earliest = adjusted.end + planBreak;
    } else {
      attention.add(block.taskId);
    }
  }
  return blocks;
}

int nextWorkMinute(DateTime now) => math.min(
  midnight,
  math.max(
    workdayStart,
    ((now.hour * 60 +
                now.minute +
                (now.second > 0 || now.millisecond > 0 ? 1 : 0) +
                14) ~/
            15) *
        15,
  ),
);

bool fitsToday(TodayBlock block, Iterable<TodayBlock> others, int windowEnd) =>
    block.start >= workdayStart &&
    block.duration > 0 &&
    block.end <= windowEnd &&
    others.every(
      (other) =>
          block.end + planBreak <= other.start ||
          other.end + planBreak <= block.start,
    );

int? firstWorkSlot(
  Iterable<TodayBlock> blocks,
  int earliest,
  int duration,
  int end,
) {
  final ordered = blocks.toList()..sort((a, b) => a.start.compareTo(b.start));
  var start = earliest;
  for (final block in ordered) {
    if (start + duration + planBreak <= block.start) break;
    start = math.max(start, block.end + planBreak);
  }
  return start + duration <= end ? start : null;
}

TodayPlan generateTodayPlan(
  List<Task> tasks,
  DateTime now, {
  DailyPlan? legacy,
}) {
  final today = taskDate(now);
  final tomorrow = DateTime(today.year, today.month, today.day + 1);
  final horizon = DateTime(today.year, today.month, today.day + 7);
  int priority(Task task) {
    if (task.dueDate == today) return 0;
    if (task.dueDate == tomorrow) return 1;
    return task.dueDate.isBefore(today) ? 2 : 3;
  }

  final attention = <String>{};
  final existing = dailyTimelineTasks(
    legacy,
    tasks,
    today,
  ).where((task) => !task.isCompleted).toList();
  final existingIds = existing.map((task) => task.id).toSet();
  final previousBlocks = focusBlocks(legacy, existing).toList();
  final windowEnd = previousBlocks.fold(
    defaultWorkdayEnd,
    (end, block) => math.min(midnight, math.max(end, block.end)),
  );
  final blocks = _spaceExistingBlocks(
    [
      for (final block in previousBlocks)
        TodayBlock(block.task.id, block.start, block.duration, manual: true),
    ],
    windowEnd,
    attention,
  );

  final ranked =
      tasks
          .where(
            (task) =>
                !task.isCompleted &&
                (task.workDate == null || task.workDate!.isBefore(today)) &&
                !existingIds.contains(task.id) &&
                !task.dueDate.isAfter(horizon),
          )
          .toList()
        ..sort((a, b) {
          final tier = priority(a).compareTo(priority(b));
          if (tier != 0) return tier;
          final deadline = a.dueDate.compareTo(b.dueDate);
          return deadline != 0 ? deadline : a.id.compareTo(b.id);
        });
  for (final task in ranked) {
    if (blocks.length >= maxTodayTasks) break;
    final duration = task.estimatedMinutes ?? 30;
    final start = firstWorkSlot(
      blocks,
      nextWorkMinute(now),
      duration,
      windowEnd,
    );
    if (start == null) {
      attention.add(task.id);
    } else {
      blocks.add(TodayBlock(task.id, start, duration));
    }
  }
  return TodayPlan(windowEnd: windowEnd, blocks: blocks, attention: attention);
}

List<TodayBlock> retimeForFocus(
  TodayPlan plan,
  Map<String, Task> tasks,
  DailyCheckIn checkIn,
  int earliest,
) {
  final movable =
      plan.blocks
          .where(
            (block) =>
                !block.manual &&
                block.start >= earliest &&
                tasks[block.taskId]?.isCompleted == false,
          )
          .toList()
        ..sort(
          (a, b) => tasks[b.taskId]!.difficulty.index.compareTo(
            tasks[a.taskId]!.difficulty.index,
          ),
        );
  final fixed = plan.blocks.where((block) => !movable.contains(block)).toList();
  final baseline = checkIn.focusAt(checkIn.peakHour);
  double score(TodayBlock block) {
    final midpoint = (block.start + block.duration / 2) / 60;
    final focus = checkIn.focusAt(midpoint);
    return switch (tasks[block.taskId]!.difficulty) {
      TaskDifficulty.difficult => focus,
      TaskDifficulty.medium =>
        -(focus - baseline * .55).abs() -
            (midpoint - checkIn.peakHour).abs() * .02,
      TaskDifficulty.easy => -focus,
    };
  }

  // Repack movable blocks first. If a fragmented window prevents that, improve
  // the existing valid layout one block at a time so no task is dropped.
  TodayBlock? best(TodayBlock block, List<TodayBlock> occupied) {
    TodayBlock? result;
    for (
      var minute = earliest;
      minute + block.duration <= plan.windowEnd;
      minute++
    ) {
      final candidate = TodayBlock(block.taskId, minute, block.duration);
      if (fitsToday(candidate, occupied, plan.windowEnd) &&
          (result == null || score(candidate) > score(result))) {
        result = candidate;
      }
    }
    return result;
  }

  final result = [...fixed];
  for (final block in movable) {
    final placement = best(block, result);
    if (placement == null) {
      final fallback = [...plan.blocks];
      for (final original in movable) {
        fallback.remove(original);
        fallback.add(best(original, fallback) ?? original);
      }
      return fallback;
    }
    result.add(placement);
  }
  return result;
}

abstract interface class TodayPlanRepository {
  Stream<TodayPlan?> watch(TodayPlanKey key);
  Future<void> ensure(TodayPlanKey key, List<Task> tasks, DateTime now);
  Future<void> save(TodayPlanKey key, TodayPlan plan);
}

class FirestoreTodayPlans implements TodayPlanRepository {
  FirestoreTodayPlans(this.db);

  final FirebaseFirestore db;

  DocumentReference<Map<String, dynamic>> _doc(TodayPlanKey key) => db
      .collection('users')
      .doc(key.user)
      .collection('todayPlans')
      .doc(key.date);

  @override
  Stream<TodayPlan?> watch(TodayPlanKey key) => _doc(key).snapshots().map(
    (snapshot) => snapshot.exists ? TodayPlan.fromMap(snapshot.data()!) : null,
  );

  @override
  Future<void> ensure(TodayPlanKey key, List<Task> _, DateTime now) =>
      db.runTransaction((transaction) async {
        final doc = _doc(key);
        if ((await transaction.get(doc)).exists) return;
        final user = doc.parent.parent!;
        final legacy = await transaction.get(
          user.collection('dailyPlans').doc(key.date),
        );
        // Seed from the server so an incomplete local cache can't become the
        // only automatic plan for this date.
        final taskSnapshot = await user
            .collection('tasks')
            .get(const GetOptions(source: Source.server));
        final tasks = taskSnapshot.docs
            .map((task) => Task.fromMap(task.id, task.data()))
            .toList();
        transaction.set(
          doc,
          generateTodayPlan(
            tasks,
            now,
            legacy: legacy.exists ? DailyPlan.fromMap(legacy.data()!) : null,
          ).toMap(),
        );
      });

  @override
  Future<void> save(TodayPlanKey key, TodayPlan plan) =>
      db.runTransaction((transaction) async {
        final doc = _doc(key);
        final previous = (await transaction.get(doc)).data();
        if (previous == null || previous['revision'] != plan.revision - 1) {
          throw StateError('The plan changed. Review the latest version.');
        }
        transaction.set(doc, plan.toMap());
      });
}

final todayPlanRepositoryProvider = Provider<TodayPlanRepository>(
  (ref) => FirestoreTodayPlans(FirebaseFirestore.instance),
);
final todayPlanKeyProvider = Provider<TodayPlanKey?>((ref) {
  final user = ref.watch(taskUserIdProvider);
  if (user == null) return null;
  final date =
      ref.watch(localDateProvider).asData?.value ?? checkInDate(DateTime.now());
  return (user: user, date: date);
});
final savedTodayPlanProvider = StreamProvider.autoDispose
    .family<TodayPlan?, TodayPlanKey>((ref, key) {
      return ref.watch(todayPlanRepositoryProvider).watch(key);
    }, retry: (_, _) => null);
final todayPlanProvider = Provider<AsyncValue<TodayPlan?>>((ref) {
  final key = ref.watch(todayPlanKeyProvider);
  if (key == null) return const AsyncData(null);
  return ref.watch(savedTodayPlanProvider(key));
});
final initializeTodayPlanProvider = FutureProvider.autoDispose<void>((
  ref,
) async {
  final key = ref.watch(todayPlanKeyProvider);
  if (key == null) return;
  final tasks = ref.watch(tasksProvider).asData?.value;
  final plan = ref.watch(todayPlanProvider).asData;
  final now = DateTime.now();
  if (tasks == null ||
      plan == null ||
      plan.value != null ||
      key.date != checkInDate(now)) {
    return;
  }
  await ref.watch(todayPlanRepositoryProvider).ensure(key, tasks, now);
}, retry: (_, _) => null);

void retryTodayPlan(WidgetRef ref) {
  final key = ref.read(todayPlanKeyProvider);
  if (key != null) ref.invalidate(savedTodayPlanProvider(key));
  ref.invalidate(initializeTodayPlanProvider);
}
