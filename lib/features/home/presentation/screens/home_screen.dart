import '../../../check_in/check_in.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../auth/providers/auth_providers.dart';
import '../../../tasks/task.dart';
import '../../../tasks/tasks_provider.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  static const _pageBackground = Color(0xFFF7F5FF);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);
    final user = switch (authState) {
      AsyncData(:final value) => value,
      _ => null,
    };
    final displayName = user?.displayName?.trim();
    final username = displayName != null && displayName.isNotEmpty
        ? displayName
        : 'there';

    return ColoredBox(
      color: _pageBackground,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _HomeHeader(username: username),
            const SizedBox(height: 14),
            const CheckInSummary(),
            const SizedBox(height: 12),
            const _NextFocusCard(),
            const SizedBox(height: 18),
            const _PlanSection(),
            const SizedBox(height: 18),
            const _DeadlinesSection(),
          ],
        ),
      ),
    );
  }
}

class _HomeHeader extends StatefulWidget {
  const _HomeHeader({required this.username});

  final String username;

  @override
  State<_HomeHeader> createState() => _HomeHeaderState();
}

class _HomeHeaderState extends State<_HomeHeader> with WidgetsBindingObserver {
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
    final greeting = switch (_now.hour) {
      >= 5 && < 12 => 'Good morning',
      >= 12 && < 17 => 'Good afternoon',
      >= 17 && < 21 => 'Good evening',
      _ => 'Good night',
    };
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                MaterialLocalizations.of(context).formatFullDate(_now),
                style: TextStyle(
                  color: Color(0xFF8882A5),
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                '$greeting, ${widget.username} ✦',
                style: const TextStyle(
                  color: Color(0xFF120D2D),
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.2,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFB6EDFF), Color(0xFF4274A6)],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFF8242F0), width: 2),
              ),
              child: const Icon(
                Icons.person_rounded,
                color: Colors.white,
                size: 30,
              ),
            ),
            Positioned(
              right: -2,
              bottom: -2,
              child: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: const Color(0xFF5CC48B),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 3),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _NextFocusCard extends StatelessWidget {
  const _NextFocusCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x160B0734),
            blurRadius: 22,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF8451F1), Color(0xFF4A1CB7)],
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Icon(
              Icons.bolt_rounded,
              color: Colors.white,
              size: 30,
            ),
          ),
          const SizedBox(width: 18),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'NEXT FOCUS BLOCK · IN 25 MIN',
                  style: TextStyle(
                    color: Color(0xFF7042DD),
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'AP Bio — Cell Respiration',
                  style: TextStyle(
                    color: Color(0xFF17112F),
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  '⏱  2 × 25 min Pomodoro · peak window',
                  style: TextStyle(color: Color(0xFF8D87AA), fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            onPressed: () {},
            style: IconButton.styleFrom(
              backgroundColor: const Color(0xFF151131),
              minimumSize: const Size(40, 40),
            ),
            icon: const Icon(Icons.play_arrow_rounded, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

class _PlanSection extends ConsumerWidget {
  const _PlanSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                "Today's Plan",
                style: TextStyle(
                  color: Color(0xFF17112F),
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            IconButton.filled(
              tooltip: 'Add tasks',
              onPressed: () => context.push('/capture'),
              style: IconButton.styleFrom(
                backgroundColor: const Color(0xFF8946F5),
                foregroundColor: Colors.white,
                minimumSize: const Size(36, 36),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              icon: const Icon(Icons.add_rounded),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const _TaskList(upcoming: false),
      ],
    );
  }
}

class _DeadlinesSection extends ConsumerWidget {
  const _DeadlinesSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Upcoming Deadlines',
          style: TextStyle(
            color: Color(0xFF17112F),
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 14),
        const _TaskList(upcoming: true),
      ],
    );
  }
}

class _TaskList extends ConsumerWidget {
  const _TaskList({required this.upcoming});
  final bool upcoming;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(tasksProvider)
        .when(
          skipLoadingOnRefresh: false,
          skipLoadingOnReload: false,
          loading: () => const Padding(
            padding: EdgeInsets.all(12),
            child: LinearProgressIndicator(semanticsLabel: 'Loading tasks'),
          ),
          error: (_, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Could not load tasks. Please try again.',
                style: TextStyle(color: Color(0xFFB3261E)),
              ),
              TextButton(
                onPressed: () {
                  final userId = ref.read(taskUserIdProvider);
                  if (userId != null) ref.invalidate(userTasksProvider(userId));
                },
                child: const Text('Retry'),
              ),
            ],
          ),
          data: (allTasks) {
            final today = taskDate(DateTime.now());
            final tasks =
                allTasks
                    .where(
                      (task) => upcoming
                          ? task.dueDate.isAfter(today)
                          : task.dueDate == today,
                    )
                    .toList()
                  ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
            if (tasks.isEmpty) {
              return Text(
                upcoming
                    ? 'No upcoming deadlines'
                    : 'There is nothing due today',
                style: const TextStyle(color: Color(0xFF8882A5)),
              );
            }
            if (upcoming) {
              return LayoutBuilder(
                builder: (context, constraints) {
                  final width = ((constraints.maxWidth - 16) / 3)
                      .clamp(112.0, 180.0)
                      .toDouble();
                  return SizedBox(
                    height:
                        148 * MediaQuery.textScalerOf(context).scale(12) / 12,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: tasks.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) => _UpcomingTaskCard(
                        task: tasks[index],
                        index: index,
                        width: width,
                      ),
                    ),
                  );
                },
              );
            }
            return Column(
              children: [
                for (var index = 0; index < tasks.length; index++)
                  _TodayTaskRow(task: tasks[index], index: index),
              ],
            );
          },
        );
  }
}

const _taskColors = [
  Color(0xFF7544E5),
  Color(0xFFE94B64),
  Color(0xFF45AA83),
  Color(0xFFD99528),
];
const _deadlineGradients = [
  [Color(0xFFE94362), Color(0xFFA92742)],
  [Color(0xFF8956EF), Color(0xFF5430B8)],
  [Color(0xFF58B6EC), Color(0xFF337EB7)],
];

void _showTaskDetails(BuildContext context, Task task) {
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      alignment: Alignment.center,
      backgroundColor: const Color(0xFFF7F5FF),
      surfaceTintColor: Colors.transparent,
      titleTextStyle: const TextStyle(
        color: Color(0xFF17112F),
        fontSize: 22,
        fontWeight: FontWeight.w700,
      ),
      contentTextStyle: const TextStyle(
        color: Color(0xFF403652),
        fontSize: 16,
        height: 1.5,
      ),
      scrollable: true,
      title: Text(task.title),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _TaskLabels(task: task),
            const SizedBox(height: 8),
            Text(
              'Estimated duration: ${formatDuration(task.estimatedMinutes)}',
            ),
            const SizedBox(height: 12),
            Text(
              'Due ${MaterialLocalizations.of(context).formatFullDate(task.dueDate)}',
            ),
            if (task.notes != null) ...[
              const SizedBox(height: 16),
              Text(task.notes!, style: const TextStyle(height: 1.5)),
            ],
          ],
        ),
      ),
      actions: [
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF6226C5),
            foregroundColor: Colors.white,
            minimumSize: const Size(88, 48),
          ),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}

class _TaskLabels extends StatelessWidget {
  const _TaskLabels({required this.task, this.onDark = false});
  final Task task;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final difficulty = switch (task.difficulty) {
      TaskDifficulty.easy => 'Easy',
      TaskDifficulty.medium => 'Medium',
      TaskDifficulty.difficult => 'Difficult',
    };
    return Wrap(
      spacing: 5,
      runSpacing: 4,
      children: [
        for (final label in [
          if (task.subject != null) task.subject!,
          difficulty,
        ])
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: onDark
                  ? Colors.white.withValues(alpha: 0.18)
                  : const Color(0xFFEEE6FF),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: onDark ? Colors.white : const Color(0xFF7544E5),
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }
}

class _TodayTaskRow extends StatelessWidget {
  const _TodayTaskRow({required this.task, required this.index});
  final Task task;
  final int index;

  @override
  Widget build(BuildContext context) {
    final color = _taskColors[index % _taskColors.length];
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          const SizedBox(
            width: 42,
            child: Column(
              children: [
                Text(
                  'DUE',
                  style: TextStyle(
                    color: Color(0xFF403652),
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'TODAY',
                  style: TextStyle(color: Color(0xFF9188AA), fontSize: 9),
                ),
              ],
            ),
          ),
          Expanded(
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                onTap: () => _showTaskDetails(context, task),
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [color.withValues(alpha: 0.75), color],
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          task.subject == null
                              ? Icons.description_rounded
                              : Icons.school_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              task.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF201831),
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (task.notes != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                task.notes!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFF9188AA),
                                  fontSize: 11,
                                ),
                              ),
                            ],
                            const SizedBox(height: 5),
                            _TaskLabels(task: task),
                          ],
                        ),
                      ),
                    ],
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

class _UpcomingTaskCard extends StatelessWidget {
  const _UpcomingTaskCard({
    required this.task,
    required this.index,
    required this.width,
  });
  final Task task;
  final int index;
  final double width;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final days = DateTime.utc(
      task.dueDate.year,
      task.dueDate.month,
      task.dueDate.day,
    ).difference(DateTime.utc(today.year, today.month, today.day)).inDays;
    final date = MaterialLocalizations.of(
      context,
    ).formatShortDate(task.dueDate);
    return SizedBox(
      width: width,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: _deadlineGradients[index % _deadlineGradients.length],
          ),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => _showTaskDetails(context, task),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.description_outlined,
                        color: Colors.white,
                        size: 18,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          task.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            height: 1.2,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  _TaskLabels(task: task, onDark: true),
                  const SizedBox(height: 5),
                  Text(
                    '$date · ${days}d',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 10),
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
