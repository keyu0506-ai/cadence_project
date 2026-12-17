import 'package:flutter/material.dart';

import '../../app/cadence_theme.dart';

class LavendaysDateOption extends StatelessWidget {
  const LavendaysDateOption({
    super.key,
    required this.date,
    required this.selected,
    required this.onTap,
    this.tapKey,
  });

  final DateTime date;
  final bool selected;
  final VoidCallback onTap;
  final Key? tapKey;

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    final weekday = localizations.narrowWeekdays[date.weekday % 7];
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(CadenceRadii.control),
      side: BorderSide(
        color: selected ? CadenceColors.action : CadenceColors.outline,
      ),
    );
    return Semantics(
      button: true,
      selected: selected,
      label: localizations.formatFullDate(date),
      onTap: onTap,
      child: Material(
        color: selected ? CadenceColors.selection : CadenceColors.surface,
        shape: shape,
        child: InkWell(
          key: tapKey,
          onTap: onTap,
          excludeFromSemantics: true,
          customBorder: shape,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.all(CadenceSpacing.xs),
              child: ExcludeSemantics(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(weekday, style: CadenceTextStyles.metadata),
                    Text(
                      localizations.formatDecimal(date.day),
                      style: CadenceTextStyles.timeLabel.copyWith(
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
