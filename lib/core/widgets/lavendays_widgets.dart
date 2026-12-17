import 'package:flutter/material.dart' as material;
import 'package:flutter/material.dart' hide TextField;

import '../../app/cadence_theme.dart' show LavendaysBrand;
import '../design_system/lavendays.dart';

class LavendaysClockTile extends StatelessWidget {
  const LavendaysClockTile({super.key, this.size = Lavendays.clockTileSize});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Lavendays.clockTile,
        borderRadius: BorderRadius.circular(
          Lavendays.radiusXl * size / Lavendays.clockTileSize,
        ),
        boxShadow: Lavendays.shadowCard,
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(LavendaysBrand.clockAsset, excludeFromSemantics: true),
    );
  }
}

class ScreenHeader extends StatelessWidget {
  const ScreenHeader({super.key, required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Lavendays.space8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(header: true, child: Text(title, style: Lavendays.display)),
        const SizedBox(height: Lavendays.space2),
        Text(subtitle, style: Lavendays.body),
      ],
    ),
  );
}

const _cardPadding = EdgeInsets.symmetric(
  horizontal: Lavendays.space5,
  vertical: Lavendays.space4,
);

class _PaperCard extends StatelessWidget {
  const _PaperCard({
    required this.child,
    this.highlighted = false,
    this.onTap,
    this.padding = _cardPadding,
  });

  final Widget child;
  final bool highlighted;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(Lavendays.radiusLg));
    final content = Padding(padding: padding, child: child);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: highlighted ? null : Lavendays.shadowCard,
      ),
      child: Material(
        color: highlighted ? Lavendays.selection : Lavendays.surface,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: onTap == null ? content : InkWell(onTap: onTap, child: content),
      ),
    );
  }
}

typedef SummaryStat = ({IconData icon, String label, VoidCallback? onTap});

class SummaryStrip extends StatelessWidget {
  const SummaryStrip({super.key, required this.stats});

  final List<SummaryStat> stats;

  @override
  Widget build(BuildContext context) => _PaperCard(
    padding: EdgeInsets.zero,
    child: LayoutBuilder(
      builder: (context, constraints) {
        assert(stats.length >= 2 && stats.length <= 3);
        final stacked =
            constraints.maxWidth < stats.length * 136 ||
            MediaQuery.textScalerOf(context).scale(17) > 21;
        final children = <Widget>[];
        for (final stat in stats) {
          if (children.isNotEmpty) {
            children.add(
              stacked
                  ? const Divider()
                  : const VerticalDivider(
                      width: 1,
                      indent: Lavendays.space3,
                      endIndent: Lavendays.space3,
                      color: Lavendays.border,
                    ),
            );
          }
          final content = ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.all(Lavendays.space2),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(stat.icon, color: Lavendays.ink, size: 24),
                  const SizedBox(width: Lavendays.space2),
                  Flexible(child: Text(stat.label, style: Lavendays.body)),
                ],
              ),
            ),
          );
          final item = stat.onTap == null
              ? content
              : InkWell(onTap: stat.onTap, child: content);
          children.add(stacked ? item : Expanded(child: item));
        }
        return stacked
            ? Column(children: children)
            : IntrinsicHeight(child: Row(children: children));
      },
    ),
  );
}

class _TimedTitle extends StatelessWidget {
  const _TimedTitle({
    required this.title,
    required this.style,
    this.time,
    this.timeStyle = Lavendays.time,
  });

  final String title;
  final String? time;
  final TextStyle style;
  final TextStyle timeStyle;

  @override
  Widget build(BuildContext context) {
    final titleText = Text(title, style: style);
    final time = this.time;
    if (time == null) return titleText;
    final timeText = Text(time, style: timeStyle, textAlign: TextAlign.end);
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 140 ||
            MediaQuery.textScalerOf(context).scale(17) > 26) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [titleText, timeText],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: titleText),
            const SizedBox(width: Lavendays.space3),
            timeText,
          ],
        );
      },
    );
  }
}

class UpNextCard extends StatelessWidget {
  const UpNextCard({
    super.key,
    required this.title,
    required this.time,
    this.onTap,
  });

  final String title;
  final String time;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => _PaperCard(
    highlighted: true,
    onTap: onTap,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Up next', style: Lavendays.bodyStrong),
        const SizedBox(height: Lavendays.space1),
        _TimedTitle(title: title, time: time, style: Lavendays.feature),
      ],
    ),
  );
}

typedef AgendaEntry = ({String title, String time});

class AgendaList extends StatelessWidget {
  const AgendaList({
    super.key,
    required this.entries,
    this.emptyLabel = 'Nothing else today',
  });

  final List<AgendaEntry> entries;
  final String emptyLabel;

  @override
  Widget build(BuildContext context) => _PaperCard(
    padding: const EdgeInsets.symmetric(horizontal: Lavendays.space5),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (entries.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Lavendays.space4),
            child: Text(
              emptyLabel,
              style: Lavendays.body.copyWith(color: Lavendays.secondary),
            ),
          ),
        for (final (index, entry) in entries.indexed) ...[
          if (index > 0) const Divider(),
          Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(vertical: Lavendays.space4),
            child: _TimedTitle(
              title: entry.title,
              time: entry.time,
              style: Lavendays.item,
            ),
          ),
        ],
      ],
    ),
  );
}

class TaskRow extends StatelessWidget {
  const TaskRow({
    super.key,
    required this.title,
    this.time,
    required this.checked,
    this.onChanged,
  });

  final String title;
  final String? time;
  final bool checked;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final change = onChanged;
    void toggle() => change?.call(!checked);
    return Semantics(
      label: title,
      value: time,
      checked: checked,
      enabled: change != null,
      onTap: change == null ? null : toggle,
      excludeSemantics: true,
      child: _PaperCard(
        onTap: change == null ? null : toggle,
        child: Row(
          children: [
            Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: checked ? Lavendays.action : Lavendays.surface,
                borderRadius: BorderRadius.circular(Lavendays.radiusSm),
                border: Border.all(
                  color: checked ? Lavendays.action : Lavendays.outline,
                  width: 1.5,
                ),
              ),
              child: checked
                  ? const Icon(
                      Icons.check_rounded,
                      color: Lavendays.onAction,
                      size: 20,
                    )
                  : null,
            ),
            const SizedBox(width: Lavendays.space4),
            Expanded(
              child: _TimedTitle(
                title: title,
                time: time,
                style: checked
                    ? Lavendays.item.copyWith(
                        color: Lavendays.secondary,
                        decoration: TextDecoration.lineThrough,
                      )
                    : Lavendays.item,
                timeStyle: checked
                    ? Lavendays.time.copyWith(color: Lavendays.secondary)
                    : Lavendays.time,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class DateStrip extends StatelessWidget {
  const DateStrip({
    super.key,
    required this.dates,
    required this.selectedDate,
    required this.onChanged,
  });

  final List<DateTime> dates;
  final DateTime selectedDate;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    return _PaperCard(
      padding: const EdgeInsets.all(Lavendays.space2),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final dayWidth =
              (48 * MediaQuery.textScalerOf(context).scale(17) / 17).clamp(
                48.0,
                double.infinity,
              );
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: constraints.maxWidth),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final date in dates)
                    _DateButton(
                      date: date,
                      minWidth: dayWidth,
                      selected: DateUtils.isSameDay(selectedDate, date),
                      onTap: () => onChanged(date),
                      label: localizations.formatFullDate(date),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DateButton extends StatelessWidget {
  const _DateButton({
    required this.date,
    required this.selected,
    required this.onTap,
    required this.label,
    required this.minWidth,
  });

  final DateTime date;
  final bool selected;
  final VoidCallback onTap;
  final String label;
  final double minWidth;

  @override
  Widget build(BuildContext context) {
    final weekday = const [
      'Mon',
      'Tue',
      'Wed',
      'Thu',
      'Fri',
      'Sat',
      'Sun',
    ][date.weekday - 1];
    final color = selected ? Lavendays.action : Lavendays.ink;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(Lavendays.radiusXl),
      side: selected
          ? const BorderSide(color: Lavendays.action, width: 1.5)
          : BorderSide.none,
    );
    return Semantics(
      label: label,
      button: true,
      selected: selected,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: selected ? Lavendays.selection : Lavendays.surface,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: onTap,
          child: Container(
            constraints: BoxConstraints(minWidth: minWidth, minHeight: 48),
            padding: const EdgeInsets.all(Lavendays.space1),
            child: Column(
              children: [
                Text(weekday, style: Lavendays.dateDay.copyWith(color: color)),
                Text(
                  MaterialLocalizations.of(context).formatDecimal(date.day),
                  style: Lavendays.dateNum.copyWith(color: color),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class TextField extends StatelessWidget {
  const TextField({
    super.key,
    required this.label,
    required this.controller,
    this.onChanged,
    this.error,
    this.enabled = true,
  });

  final String label;
  final TextEditingController controller;
  final ValueChanged<String>? onChanged;
  final String? error;
  final bool enabled;

  @override
  Widget build(BuildContext context) => material.TextField(
    controller: controller,
    onChanged: onChanged,
    enabled: enabled,
    style: Lavendays.body,
    decoration: InputDecoration(labelText: label, errorText: error),
  );
}

enum StatusTone { success, warning, error }

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.tone, required this.label});

  final StatusTone tone;
  final String label;

  @override
  Widget build(BuildContext context) {
    final (fill, iconInk, icon) = switch (tone) {
      StatusTone.success => (
        Lavendays.successSurface,
        Lavendays.successInk,
        Icons.check_rounded,
      ),
      StatusTone.warning => (
        Lavendays.warningSurface,
        Lavendays.warningInk,
        Icons.warning_amber_rounded,
      ),
      StatusTone.error => (
        Lavendays.errorSurface,
        Lavendays.errorInk,
        Icons.cancel_outlined,
      ),
    };
    return Container(
      constraints: const BoxConstraints(minHeight: 40),
      padding: const EdgeInsets.symmetric(
        horizontal: Lavendays.space3,
        vertical: Lavendays.space2,
      ),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(Lavendays.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: iconInk, size: 18),
          const SizedBox(width: Lavendays.space1),
          Flexible(child: Text(label, style: Lavendays.label)),
        ],
      ),
    );
  }
}

enum ButtonVariant { primary, secondary, text }

class Button extends StatelessWidget {
  const Button({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = ButtonVariant.primary,
    this.loading = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final ButtonVariant variant;
  final bool loading;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final action = loading ? null : onPressed;
    final text = Text(label, textAlign: TextAlign.center);
    final child = loading
        ? Semantics(
            liveRegion: true,
            label: 'Loading',
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: Lavendays.space2,
              children: [
                SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Lavendays.secondary,
                    value: MediaQuery.disableAnimationsOf(context) ? 0.5 : null,
                  ),
                ),
                text,
              ],
            ),
          )
        : text;
    return switch (variant) {
      ButtonVariant.primary => FilledButton(onPressed: action, child: child),
      ButtonVariant.secondary when icon != null => OutlinedButton.icon(
        onPressed: action,
        icon: Icon(icon),
        label: child,
      ),
      ButtonVariant.secondary => OutlinedButton(
        onPressed: action,
        child: child,
      ),
      ButtonVariant.text => TextButton(onPressed: action, child: child),
    };
  }
}

class SuggestionCard extends StatelessWidget {
  const SuggestionCard({
    super.key,
    required this.question,
    required this.actionLabel,
    required this.onReview,
    this.onDismiss,
  });

  final String question;
  final String actionLabel;
  final VoidCallback onReview;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) => _PaperCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(question, style: Lavendays.prompt),
        const SizedBox(height: Lavendays.space4),
        Button(label: actionLabel, onPressed: onReview),
        if (onDismiss != null)
          Button(
            label: 'Dismiss',
            variant: ButtonVariant.text,
            onPressed: onDismiss,
          ),
      ],
    ),
  );
}

class BottomNav extends StatelessWidget {
  const BottomNav({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    this.destinations = const [
      NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Today'),
      NavigationDestination(
        icon: Icon(Icons.calendar_today_outlined),
        label: 'Calendar',
      ),
      NavigationDestination(
        icon: Icon(Icons.check_box_outlined),
        label: 'Tasks',
      ),
    ],
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final List<NavigationDestination> destinations;

  @override
  Widget build(BuildContext context) => Material(
    color: Lavendays.surface,
    child: SafeArea(
      top: false,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: Lavendays.border)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (index, destination) in destinations.indexed)
              Expanded(
                child: Semantics(
                  selected: index == selectedIndex,
                  button: true,
                  child: InkWell(
                    onTap: () => onSelected(index),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Lavendays.space1,
                        vertical: Lavendays.space3,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 60,
                            height: Lavendays.space8,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: index == selectedIndex
                                  ? Lavendays.selection
                                  : Colors.transparent,
                              borderRadius: const BorderRadius.all(
                                Radius.circular(Lavendays.radiusPill),
                              ),
                            ),
                            child: IconTheme.merge(
                              data: IconThemeData(
                                size: 22,
                                color: index == selectedIndex
                                    ? Lavendays.action
                                    : Lavendays.secondary,
                              ),
                              child: destination.icon,
                            ),
                          ),
                          const SizedBox(height: Lavendays.space1),
                          Text(
                            destination.label,
                            textAlign: TextAlign.center,
                            style: Lavendays.caption.copyWith(
                              color: index == selectedIndex
                                  ? Lavendays.ink
                                  : Lavendays.secondary,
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
      ),
    ),
  );
}
