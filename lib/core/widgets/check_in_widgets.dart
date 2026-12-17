import 'package:flutter/material.dart';

import '../design_system/lavendays.dart';
import 'lavendays_widgets.dart' show Button;

class CheckInStepLayout extends StatelessWidget {
  const CheckInStepLayout({
    super.key,
    required this.step,
    required this.icon,
    required this.title,
    required this.child,
    required this.onContinue,
    this.description,
    this.onBack,
    this.message,
    this.saving = false,
  });

  static const totalSteps = 4;
  final int step;
  final String icon;
  final String title;
  final String? description;
  final Widget child;
  final VoidCallback onContinue;
  final VoidCallback? onBack;
  final String? message;
  final bool saving;

  @override
  Widget build(BuildContext context) {
    final secondary = Lavendays.label.copyWith(color: Lavendays.secondary);
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: Lavendays.space3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (step == 0) ...[
                  Text(
                    '☀️ Start your day with a quick check-in. Four questions shape today’s focus curve.',
                    style: secondary,
                  ),
                  const SizedBox(height: Lavendays.space4),
                ],
                Row(
                  children: [
                    for (var index = 0; index < totalSteps; index++) ...[
                      if (index > 0) const SizedBox(width: Lavendays.space1),
                      Expanded(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: index <= step
                                ? Lavendays.action
                                : Lavendays.border,
                            borderRadius: const BorderRadius.all(
                              Radius.circular(Lavendays.radiusPill),
                            ),
                          ),
                          child: const SizedBox(height: Lavendays.space1),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: Lavendays.space2),
                Text('${step + 1} of $totalSteps', style: secondary),

                if (onBack != null) ...[
                  const SizedBox(height: Lavendays.space3),
                  IconButton.filledTonal(
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).backButtonTooltip,
                    style: IconButton.styleFrom(
                      backgroundColor: Lavendays.border,
                      foregroundColor: Lavendays.ink,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.all(
                          Radius.circular(Lavendays.radiusMd),
                        ),
                      ),
                    ),
                    onPressed: saving ? null : onBack,
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                ],
                SizedBox(
                  height: onBack == null ? Lavendays.space8 : Lavendays.space4,
                ),
                ExcludeSemantics(
                  child: Text(icon, style: Lavendays.checkInEmoji),
                ),
                const SizedBox(height: Lavendays.space4),
                Semantics(
                  header: true,
                  child: Text(title, style: Lavendays.checkInQuestion),
                ),
                if (description != null) ...[
                  const SizedBox(height: Lavendays.space1),
                  Text(description!, style: secondary),
                ],
                const SizedBox(height: Lavendays.space6),
                child,
              ],
            ),
          ),
        ),
        SliverFillRemaining(
          hasScrollBody: false,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: Lavendays.space4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (message != null) ...[
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        message!,
                        style: Lavendays.label.copyWith(
                          color: Lavendays.errorInk,
                        ),
                      ),
                    ),
                    const SizedBox(height: Lavendays.space2),
                  ],
                  Button(
                    label: step == totalSteps - 1 ? 'Save check-in' : 'Next',
                    icon: step == totalSteps - 1 ? Icons.check_rounded : null,
                    loading: saving,
                    onPressed: onContinue,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class CheckInTimeSlider extends StatelessWidget {
  const CheckInTimeSlider({
    super.key,
    required this.readout,
    required this.value,
    required this.minimum,
    required this.maximum,
    required this.divisions,
    required this.labels,
    required this.onChanged,
    this.onReadoutTap,
  });

  final String readout;
  final double value;
  final double minimum;
  final double maximum;
  final int divisions;
  final List<String> labels;
  final ValueChanged<double> onChanged;
  final VoidCallback? onReadoutTap;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      InkWell(
        onTap: onReadoutTap,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: onReadoutTap != null
              ? Text(readout, style: Lavendays.checkInTime)
              : Text.rich(
                  TextSpan(
                    style: Lavendays.checkInTime,
                    children: [
                      TextSpan(text: (value ~/ 60).toString()),
                      TextSpan(
                        text: ' h  ',
                        style: Lavendays.prompt.copyWith(
                          color: Lavendays.secondary,
                        ),
                      ),
                      TextSpan(
                        text: (value.round() % 60).toString().padLeft(2, '0'),
                      ),
                      TextSpan(
                        text: ' m',
                        style: Lavendays.prompt.copyWith(
                          color: Lavendays.secondary,
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ),
      const SizedBox(height: Lavendays.space4),
      SliderTheme(
        data: SliderTheme.of(context).copyWith(
          trackHeight: Lavendays.space2,
          activeTrackColor: Lavendays.action,
          inactiveTrackColor: Lavendays.border,
          thumbColor: Lavendays.action,
          thumbShape: const RoundSliderThumbShape(
            enabledThumbRadius: Lavendays.space3,
          ),
          tickMarkShape: onReadoutTap == null
              ? const RoundSliderTickMarkShape(tickMarkRadius: 1.5)
              : SliderTickMarkShape.noTickMark,
          activeTickMarkColor: Lavendays.accent,
          inactiveTickMarkColor: Lavendays.outline,
        ),
        child: Slider(
          value: value,
          min: minimum,
          max: maximum,
          divisions: divisions,
          semanticFormatterCallback: (_) => readout,
          onChanged: onChanged,
        ),
      ),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (final label in labels)
            Flexible(
              child: Text(
                label,
                style: Lavendays.caption.copyWith(color: Lavendays.secondary),
              ),
            ),
        ],
      ),
    ],
  );
}

class CheckInChoices extends StatelessWidget {
  const CheckInChoices({
    super.key,
    required this.labels,
    required this.faces,
    required this.selected,
    required this.onTap,
    this.grid = false,
  });
  final List<String> labels, faces;
  final Set<String> selected;
  final ValueChanged<String>? onTap;
  final bool grid;
  @override
  Widget build(BuildContext context) {
    Widget option(int i) {
      final label = labels[i];
      final active = selected.contains(label);
      final face = ExcludeSemantics(
        child: Text(
          faces[i],
          style: grid ? Lavendays.moodEmoji : Lavendays.choiceEmoji,
        ),
      );
      final text = Text(
        label,
        style: Lavendays.label,
        textAlign: grid ? TextAlign.center : TextAlign.start,
      );
      const mark = Icon(
        Icons.check_circle_rounded,
        color: Lavendays.action,
        size: 20,
      );
      return Semantics(
        selected: active,
        button: true,
        child: Material(
          color: active && !grid ? Lavendays.selection : Lavendays.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Lavendays.radiusMd),
            side: BorderSide(
              color: active ? Lavendays.action : Lavendays.border,
              width: active ? 1.5 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap == null ? null : () => onTap!(label),
            child: Container(
              constraints: BoxConstraints(minHeight: grid ? 88 : 52),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(
                horizontal: Lavendays.space3,
                vertical: Lavendays.space2,
              ),
              child: grid
                  ? Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: double.infinity,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              face,
                              const SizedBox(height: Lavendays.space2),
                              text,
                            ],
                          ),
                        ),
                        if (active)
                          const Positioned(right: 0, top: 0, child: mark),
                      ],
                    )
                  : Row(
                      children: [
                        face,
                        const SizedBox(width: Lavendays.space3),
                        Expanded(child: text),
                        if (active) mark,
                      ],
                    ),
            ),
          ),
        ),
      );
    }

    return Column(
      spacing: Lavendays.space2,
      children: [
        for (int i = 0; i < labels.length; i += grid ? 2 : 1)
          if (grid)
            Row(
              spacing: Lavendays.space2,
              children: [
                Expanded(child: option(i)),
                Expanded(child: option(i + 1)),
              ],
            )
          else
            option(i),
      ],
    );
  }
}

class CheckInReceipt extends StatelessWidget {
  const CheckInReceipt({
    super.key,
    required this.time,
    required this.answers,
    required this.onEdit,
  });
  final String? time;
  final List<String> answers;
  final VoidCallback onEdit;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('✅ You’re checked in', style: Lavendays.bodyStrong),
              if (time != null)
                Text(
                  time!,
                  style: Lavendays.caption.copyWith(color: Lavendays.secondary),
                ),
            ],
          ),
          TextButton.icon(
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: const Text('Edit answers', style: Lavendays.label),
          ),
        ],
      ),
      const SizedBox(height: Lavendays.space3),
      Container(
        decoration: BoxDecoration(
          color: Lavendays.selection,
          borderRadius: BorderRadius.circular(Lavendays.radiusMd),
        ),
        padding: const EdgeInsets.all(Lavendays.space3),
        child: Wrap(
          spacing: Lavendays.space3,
          runSpacing: Lavendays.space2,
          children: [
            for (final answer in answers) Text(answer, style: Lavendays.label),
          ],
        ),
      ),
    ],
  );
}

class FocusCard extends StatelessWidget {
  const FocusCard({
    super.key,
    required this.samples,
    required this.peak,
    required this.now,
    required this.start,
    required this.end,
    required this.window,
    required this.energy,
    required this.showNow,
    required this.history,
  });
  final List<double> samples;
  final int peak;
  final double? now;
  final String start, end, window, energy;
  final bool showNow, history;
  static const bands = [
    Lavendays.action,
    Lavendays.accent,
    Lavendays.errorSurface,
  ];
  @override
  Widget build(BuildContext context) {
    final caption = Lavendays.caption.copyWith(
      color: Lavendays.secondary,
      fontWeight: FontWeight.w700,
    );
    return Container(
      padding: const EdgeInsets.all(Lavendays.space5),
      decoration: BoxDecoration(
        color: Lavendays.surface,
        borderRadius: BorderRadius.circular(Lavendays.radiusLg),
        border: Border.all(color: Lavendays.border),
        boxShadow: Lavendays.shadowCard,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.bolt, color: Lavendays.action),
              const SizedBox(width: Lavendays.space1),
              Expanded(
                child: Text(
                  history ? 'Estimated focus' : 'Your focus curve',
                  style: Lavendays.bodyStrong,
                ),
              ),
            ],
          ),
          if (history)
            Text(
              '$energy energy · based on your check-in',
              style: Lavendays.label,
            ),
          const SizedBox(height: Lavendays.space1),
          Text(window, style: caption),
          const SizedBox(height: Lavendays.space3),
          Semantics(
            label: 'Estimated focus, $energy energy. $window',
            child: CustomPaint(
              painter: _FocusPainter(samples, peak, now, showNow),
              child: const SizedBox(width: double.infinity, height: 120),
            ),
          ),
          const SizedBox(height: Lavendays.space1),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(child: Text(start, style: caption)),
              if (showNow)
                Expanded(
                  flex: 2,
                  child: Align(
                    alignment: Alignment(((now! - .5) * 4).clamp(-1.0, 1.0), 0),
                    child: Text('Now', style: caption),
                  ),
                ),
              Expanded(
                child: Text(end, style: caption, textAlign: TextAlign.end),
              ),
            ],
          ),
          const SizedBox(height: Lavendays.space4),
          Wrap(
            spacing: Lavendays.space4,
            runSpacing: Lavendays.space2,
            children: [
              for (int i = 0; i < 3; i++)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: bands[i],
                        borderRadius: BorderRadius.circular(Lavendays.space1),
                      ),
                    ),
                    const SizedBox(width: Lavendays.space1),
                    Text(['Hard tasks', 'Medium', 'Light'][i], style: caption),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FocusPainter extends CustomPainter {
  _FocusPainter(this.values, this.peak, this.now, this.showNow);
  final List<double> values;
  final int peak;
  final double? now;
  final bool showNow;
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height - 16;
    final dx = w / (values.length - 1), split = w * (now ?? 0);
    double y(int i) => h - values[i] * (h - 24);
    final path = Path()..moveTo(0, y(0));
    final paint = Paint();
    for (int i = 1; i < values.length; i++) {
      path.lineTo(dx * i, y(i));
      final band = values[i] >= values[peak] * .75
          ? 0
          : values[i] >= values[peak] * .45
          ? 1
          : 2;
      canvas.drawRect(
        Rect.fromLTRB(dx * (i - 1), h + 8, dx * i + .1, h + 16),
        paint
          ..color = dx * i <= split ? Lavendays.border : FocusCard.bands[band],
      );
    }
    final area = Path.from(path)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    for (final past in [true, false]) {
      canvas.save();
      canvas.clipRect(Rect.fromLTRB(past ? 0 : split, 0, past ? split : w, h));
      canvas.drawPath(
        area,
        paint
          ..style = PaintingStyle.fill
          ..color = past ? Lavendays.canvas : Lavendays.selection,
      );
      canvas.drawPath(
        path,
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = past ? 2 : 3
          ..color = past ? Lavendays.outline : Lavendays.action,
      );
      canvas.restore();
    }
    paint.style = PaintingStyle.fill;
    if (showNow) {
      for (double a = 24; a < h; a += 6) {
        canvas.drawLine(
          Offset(split, a),
          Offset(split, a + 3),
          paint
            ..strokeWidth = 1
            ..color = Lavendays.outline,
        );
      }
      final dot = Offset(split, y((split / dx).round()));
      canvas.drawCircle(dot, 6, paint..color = Lavendays.surface);
      canvas.drawCircle(dot, 4.5, paint..color = Lavendays.action);
    }
    final label = TextPainter(
      text: TextSpan(
        text: 'PEAK',
        style: Lavendays.caption.copyWith(
          color: Lavendays.surface,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final x = (peak * dx).clamp(28.0, w < 56 ? 28.0 : w - 28);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(x, 10), width: 54, height: 20),
        const Radius.circular(Lavendays.radiusPill),
      ),
      paint..color = Lavendays.action,
    );
    label.paint(canvas, Offset(x - label.width / 2, 10 - label.height / 2));
  }

  @override
  bool shouldRepaint(_FocusPainter old) =>
      values != old.values ||
      now != old.now ||
      peak != old.peak ||
      showNow != old.showNow;
}
