import 'package:flutter/material.dart';

import '../design_system/lavendays.dart';
import 'today_widgets.dart';

class TaskDifficultyBars extends StatelessWidget {
  const TaskDifficultyBars({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: Lavendays.space1 / 2,
      children: List.generate(
        count,
        (_) => const DecoratedBox(
          decoration: BoxDecoration(
            color: Lavendays.action,
            borderRadius: BorderRadius.all(
              Radius.circular(Lavendays.radiusPill),
            ),
          ),
          child: SizedBox(width: Lavendays.space1, height: Lavendays.space3),
        ),
      ),
    ),
  );
}

class TaskDetailDates extends StatelessWidget {
  const TaskDetailDates({super.key, required this.work, required this.due});

  final TaskDetailDateColumn work;
  final TaskDetailDateColumn due;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: work),
        const SizedBox(width: Lavendays.space3),
        const VerticalDivider(width: 1, thickness: 1, color: Lavendays.border),
        const SizedBox(width: Lavendays.space3),
        Expanded(child: due),
      ],
    ),
  );
}

class TaskDetailDateColumn extends StatelessWidget {
  const TaskDetailDateColumn({
    required this.icon,
    required this.label,
    this.date,
    this.text,
    this.emphasized = false,
  });

  final IconData icon;
  final String label;
  final DateTime? date;
  final String? text;
  final bool emphasized;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Icon(icon, size: 18, color: Lavendays.secondary),
          const SizedBox(width: Lavendays.space1),
          Flexible(child: Text(label, style: todayMetadata)),
        ],
      ),
      const SizedBox(height: Lavendays.space2),
      Wrap(
        spacing: Lavendays.space2,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (date != null)
            TodayDateStamp(date: date!, divided: false, emphasized: emphasized),
          if (text != null)
            Text(
              text!,
              style: Lavendays.label.copyWith(
                fontWeight: date == null ? FontWeight.w500 : FontWeight.w600,
                color: emphasized ? Lavendays.action : Lavendays.ink,
              ),
            ),
        ],
      ),
    ],
  );
}

class TaskDetailPage extends StatelessWidget {
  const TaskDetailPage({
    required this.header,
    required this.children,
    required this.footer,
  });

  final Widget header;
  final List<Widget> children;
  final Widget footer;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Lavendays.canvas,
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(Lavendays.space5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            header,
            const SizedBox(height: Lavendays.space4),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(
                  top: Lavendays.space1,
                  bottom: Lavendays.space4,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: children,
                ),
              ),
            ),
            footer,
          ],
        ),
      ),
    ),
  );
}

class TaskEditorFieldPair extends StatelessWidget {
  const TaskEditorFieldPair({required this.first, required this.second});

  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth < 310 ||
          MediaQuery.textScalerOf(context).scale(17) > 23) {
        return Column(
          children: [
            first,
            const SizedBox(height: Lavendays.space3),
            second,
          ],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: first),
          const SizedBox(width: Lavendays.space3),
          Expanded(child: second),
        ],
      );
    },
  );
}

class TaskScheduleField extends StatelessWidget {
  const TaskScheduleField({
    required this.label,
    required this.value,
    this.icon,
    this.onTap,
    this.onClear,
  });

  final String label;
  final String value;
  final IconData? icon;
  final VoidCallback? onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) => InputDecorator(
    decoration: InputDecoration(
      labelText: label,
      suffixIcon: onClear == null
          ? null
          : IconButton(
              tooltip: 'Clear ${label.toLowerCase()}',
              onPressed: onClear,
              icon: const Icon(Icons.close, size: 18),
            ),
    ),
    child: InkWell(
      onTap: onTap,
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18),
            const SizedBox(width: Lavendays.space2),
          ],
          Flexible(child: Text(value, style: Lavendays.label)),
        ],
      ),
    ),
  );
}
