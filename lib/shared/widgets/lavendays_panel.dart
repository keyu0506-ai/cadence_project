import 'package:flutter/material.dart';

import '../../app/cadence_theme.dart';

/// The flat reading surface for a related group of controls or content.
class LavendaysPanel extends StatelessWidget {
  const LavendaysPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(CadenceSpacing.md),
    this.highlighted = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: highlighted ? CadenceColors.selection : CadenceColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(CadenceRadii.card),
        side: BorderSide(
          color: highlighted ? Colors.transparent : CadenceColors.outline,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    );
  }
}
