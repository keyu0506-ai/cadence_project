import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../design_system/lavendays.dart';

final todayMetadata = Lavendays.caption.copyWith(color: Lavendays.secondary);

class TodayHeader extends StatelessWidget {
  const TodayHeader({super.key, required this.now, this.name});

  final DateTime now;
  final String? name;

  @override
  Widget build(BuildContext context) {
    final greeting = switch (now.hour) {
      < 12 => 'Good morning',
      < 18 => 'Good afternoon',
      _ => 'Good evening',
    };
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (name != null) ...[
                Text(
                  '$greeting,',
                  style: Lavendays.label.copyWith(color: Lavendays.secondary),
                ),
                const SizedBox(height: Lavendays.space1),
              ],
              Semantics(
                header: true,
                child: Text(name ?? greeting, style: Lavendays.headline),
              ),
            ],
          ),
        ),
        const SizedBox(width: Lavendays.space3),
        TodayDateStamp(date: now, header: true),
      ],
    );
  }
}

class TodayDateStamp extends StatelessWidget {
  const TodayDateStamp({
    super.key,
    required this.date,
    this.header = false,
    this.divided = true,
    this.emphasized = false,
  });

  final DateTime date;
  final bool header;
  final bool divided;
  final bool emphasized;

  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    const line = BorderSide(color: Lavendays.border);
    return Semantics(
      label: localizations.formatFullDate(date),
      excludeSemantics: true,
      child: Container(
        decoration: BoxDecoration(
          border: BorderDirectional(
            start: divided && header ? line : BorderSide.none,
            end: divided && !header ? line : BorderSide.none,
          ),
        ),
        padding: !divided
            ? EdgeInsets.zero
            : header
            ? const EdgeInsetsDirectional.only(start: Lavendays.space3)
            : const EdgeInsetsDirectional.only(end: Lavendays.space2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _weekdays[date.weekday - 1],
              style: header ? Lavendays.dateDay : todayMetadata,
            ),
            Text(
              localizations.formatDecimal(date.day),
              style: emphasized
                  ? Lavendays.dateNum.copyWith(color: Lavendays.action)
                  : Lavendays.dateNum,
            ),
            Text(_months[date.month - 1], style: todayMetadata),
          ],
        ),
      ),
    );
  }
}

class TodayTabs extends StatelessWidget {
  const TodayTabs({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: Lavendays.border)),
    ),
    child: Align(
      alignment: AlignmentDirectional.centerStart,
      child: Wrap(
        spacing: Lavendays.space6,
        children: [
          for (var i = 0; i < labels.length; i++)
            Semantics(
              selected: i == selectedIndex,
              child: InkWell(
                onTap: () => onSelected(i),
                child: Container(
                  constraints: const BoxConstraints(
                    minHeight: 48,
                    minWidth: 48,
                  ),
                  padding: const EdgeInsets.symmetric(
                    vertical: Lavendays.space2,
                  ),
                  decoration: i == selectedIndex
                      ? const BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: Lavendays.action,
                              width: Lavendays.space1,
                            ),
                          ),
                        )
                      : null,
                  child: Align(
                    alignment: Alignment.center,
                    widthFactor: 1,
                    child: Text(
                      labels[i],
                      style: Lavendays.label.copyWith(
                        color: i == selectedIndex
                            ? Lavendays.action
                            : Lavendays.secondary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class TodayPaper extends StatelessWidget {
  const TodayPaper({super.key, required this.child, this.highlighted = false});

  final Widget child;
  final bool highlighted;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      borderRadius: BorderRadius.all(Radius.circular(Lavendays.radiusLg)),
      boxShadow: Lavendays.shadowCard,
    ),
    child: Material(
      color: highlighted ? Lavendays.selection : Lavendays.surface,
      borderRadius: const BorderRadius.all(Radius.circular(Lavendays.radiusLg)),
      clipBehavior: Clip.antiAlias,
      child: child,
    ),
  );
}

class TodayTimelineCard extends StatelessWidget {
  const TodayTimelineCard({
    super.key,
    required this.time,
    required this.title,
    required this.subject,
    required this.duration,
    required this.overdue,
    required this.difficulty,
    required this.completed,
    required this.highlighted,
    required this.progressToNext,
    required this.onOpen,
    required this.onToggle,
  });

  final String time;
  final String title;
  final String subject, duration, difficulty;
  final bool overdue;
  final bool completed;
  final bool highlighted;
  final double? progressToNext;
  final VoidCallback onOpen;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final timeWidth = MediaQuery.textScalerOf(context).scale(62);
      final stackTime = timeWidth > constraints.maxWidth * .30;
      final timeStyle = highlighted
          ? todayMetadata.copyWith(
              color: Lavendays.action,
              fontWeight: FontWeight.w600,
            )
          : todayMetadata;
      final heading = Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: onOpen,
              child: Padding(
                padding: EdgeInsetsDirectional.fromSTEB(
                  highlighted ? Lavendays.space3 : Lavendays.space1,
                  Lavendays.space3,
                  0,
                  Lavendays.space3,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (stackTime) ...[
                      Text(time, style: timeStyle),
                      const SizedBox(height: Lavendays.space1),
                    ],
                    Text(
                      highlighted ? subject : '$subject · $duration',
                      style: todayMetadata,
                    ),
                    const SizedBox(height: Lavendays.space1),
                    Text(
                      title,
                      style: Lavendays.timelineTitle.copyWith(
                        fontWeight: highlighted
                            ? FontWeight.w600
                            : FontWeight.w400,
                        decoration: completed
                            ? TextDecoration.lineThrough
                            : null,
                        color: completed ? Lavendays.secondary : Lavendays.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: completed ? 'Undo completion' : 'Mark done',
            onPressed: onToggle,
            color: completed ? Lavendays.action : Lavendays.outline,
            icon: Icon(
              completed ? Icons.check_circle : Icons.radio_button_unchecked,
            ),
          ),
        ],
      );
      final card = highlighted
          ? TodayPaper(
              highlighted: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  heading,
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Lavendays.space3,
                      0,
                      Lavendays.space3,
                      Lavendays.space3,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Wrap(
                          spacing: Lavendays.space2,
                          runSpacing: Lavendays.space1,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.schedule_rounded,
                                  size: 14,
                                  color: Lavendays.secondary,
                                ),
                                const SizedBox(width: Lavendays.space1),
                                Flexible(
                                  child: Text(duration, style: todayMetadata),
                                ),
                              ],
                            ),
                            _TimelineBadge(difficulty, switch (difficulty) {
                              'Easy' => Lavendays.successInk,
                              'Difficult' => Lavendays.errorInk,
                              _ => Lavendays.warningInk,
                            }),
                            if (overdue)
                              const _TimelineBadge(
                                'Overdue',
                                Lavendays.errorInk,
                              ),
                          ],
                        ),
                        const SizedBox(height: Lavendays.space3),
                        // Preview only. Keep disabled semantics and no tap handler.
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            disabledBackgroundColor: Lavendays.action,
                            disabledForegroundColor: Lavendays.onAction,
                          ),
                          onPressed: null,
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: const Text('Start focus'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          : Material(
              color: Colors.transparent,
              child: Column(
                children: [
                  heading,
                  if (progressToNext != null)
                    const Divider(
                      height: Lavendays.space1,
                      color: Lavendays.border,
                    ),
                ],
              ),
            );
      return Padding(
        padding: const EdgeInsets.only(bottom: Lavendays.space2),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            PositionedDirectional(
              start: stackTime ? 0 : timeWidth + Lavendays.space2,
              // Each segment runs from this diamond to the next, including
              // the gap between rows, regardless of the card height.
              top: Lavendays.space6,
              bottom: -Lavendays.space6 - Lavendays.space2,
              width: Lavendays.space4,
              child: CustomPaint(
                painter: _TimelineRail(
                  progressToNext: progressToNext,
                  highlighted: highlighted,
                ),
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!stackTime)
                  SizedBox(
                    width: timeWidth,
                    child: Padding(
                      padding: const EdgeInsets.only(top: Lavendays.space4),
                      child: Text(
                        time,
                        textAlign: TextAlign.end,
                        style: timeStyle,
                      ),
                    ),
                  ),
                SizedBox(
                  width: stackTime ? Lavendays.space6 : Lavendays.space8,
                ),
                Expanded(child: card),
              ],
            ),
          ],
        ),
      );
    },
  );
}

class _TimelineBadge extends StatelessWidget {
  const _TimelineBadge(this.label, this.ink);
  final String label;
  final Color ink;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: Lavendays.space2,
      vertical: Lavendays.space1,
    ),
    decoration: BoxDecoration(
      color: Lavendays.surface,
      borderRadius: BorderRadius.circular(Lavendays.radiusPill),
    ),
    child: Text(
      label,
      style: Lavendays.caption.copyWith(
        color: ink,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

class _TimelineRail extends CustomPainter {
  final bool highlighted;
  const _TimelineRail({
    required this.progressToNext,
    required this.highlighted,
  });

  final double? progressToNext;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    const y = 0.0;
    const halfMarker = Lavendays.space1;
    final stroke = Paint()
      ..color = Lavendays.action
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    if (progressToNext case final progress?) {
      final split = Offset(x, size.height * progress);
      if (progress < 1) {
        canvas.drawLine(
          split,
          Offset(x, size.height),
          Paint()
            ..color = Lavendays.border
            ..strokeWidth = stroke.strokeWidth,
        );
      }
      if (progress > 0) canvas.drawLine(Offset(x, y), split, stroke);
    }
    final marker = Path()
      ..moveTo(x, y - halfMarker)
      ..lineTo(x + halfMarker, y)
      ..lineTo(x, y + halfMarker)
      ..lineTo(x - halfMarker, y)
      ..close();
    canvas.drawPath(
      marker,
      Paint()..color = highlighted ? Lavendays.action : Lavendays.canvas,
    );
    canvas.drawPath(marker, stroke);
  }

  @override
  bool shouldRepaint(covariant _TimelineRail oldDelegate) =>
      oldDelegate.progressToNext != progressToNext ||
      oldDelegate.highlighted != highlighted;
}

class TodayDeadlineRow extends StatelessWidget {
  const TodayDeadlineRow({
    super.key,
    required this.date,
    required this.title,
    required this.metadata,
    required this.daysAway,
    required this.onTap,
  });

  final DateTime date;
  final String title;
  final String metadata;
  final int daysAway;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final relative = Text(
      daysAway == 1 ? 'Tomorrow' : 'In $daysAway days',
      style: daysAway == 1
          ? Lavendays.caption.copyWith(
              color: Lavendays.action,
              fontWeight: FontWeight.w600,
            )
          : todayMetadata,
    );
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(Lavendays.space3),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final dateWidth = math.max(
              42.0,
              MediaQuery.textScalerOf(context).scale(33),
            );
            final stacked =
                constraints.maxWidth < 285 ||
                MediaQuery.textScalerOf(context).scale(13) > 17;
            return Row(
              children: [
                SizedBox(
                  width: dateWidth,
                  child: TodayDateStamp(date: date),
                ),
                const SizedBox(width: Lavendays.space3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(metadata, style: todayMetadata),
                      const SizedBox(height: Lavendays.space1),
                      Text(title, style: Lavendays.timelineTitle),
                      if (stacked) ...[
                        const SizedBox(height: Lavendays.space1),
                        relative,
                      ],
                    ],
                  ),
                ),
                if (!stacked) ...[
                  const SizedBox(width: Lavendays.space2),
                  relative,
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}
