import 'package:cadence_project/core/design_system/lavendays.dart';
import 'package:cadence_project/core/design_system/lavendays_gallery.dart';
import 'package:cadence_project/core/widgets/lavendays_widgets.dart' as design;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Gallery works at compact width with larger text', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildLavendaysTheme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(
            textScaler: const TextScaler.linear(2),
            disableAnimations: true,
          ),
          child: child!,
        ),
        home: const LavendaysGallery(),
      ),
    );

    expect(find.text('Today'), findsNWidgets(2));
    expect(find.text('Up next'), findsOneWidget);
    final scrollable = find.descendant(
      of: find.byType(ListView),
      matching: find.byType(Scrollable),
    ).first;
    final review = find.text('Review plan');
    await tester.scrollUntilVisible(review.hitTestable(), 180, scrollable: scrollable);
    await tester.pumpAndSettle();
    await tester.tap(review);
    await tester.pumpAndSettle();
    expect(
      find.text('Project planning would move from 11:30 AM to 1:00 PM.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    final row = find.byType(design.TaskRow);
    await tester.scrollUntilVisible(row.hitTestable(), 180, scrollable: scrollable);
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pump();
    expect(tester.widget<design.TaskRow>(row).checked, isTrue);

    final field = find.byType(TextField);
    await tester.scrollUntilVisible(field.hitTestable(), 180, scrollable: scrollable);
    await tester.pumpAndSettle();
    await tester.enterText(field, '');
    await tester.pump();
    expect(find.text('Add a name for this task.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
