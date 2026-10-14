import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cadence_project/features/check_in/check_in.dart';
import 'package:cadence_project/features/tasks/tasks_provider.dart';

class MemoryCheckIns implements CheckInRepository {
  final values = <String, DailyCheckIn>{};
  final changes = StreamController<void>.broadcast();
  bool fail = false;
  @override
  Stream<DailyCheckIn?> watch(String user, String date) async* {
    yield values['$user/$date'];
    await for (final _ in changes.stream) {
      yield values['$user/$date'];
    }
  }

  @override
  Future<void> save(String user, String date, DailyCheckIn entry) async {
    if (fail) throw StateError('offline');
    values['$user/$date'] = entry;
    changes.add(null);
  }
}

void main() {
  testWidgets('Focus graph uses the selected day and handles missing data', (
    tester,
  ) async {
    final repo = MemoryCheckIns();
    addTearDown(repo.changes.close);
    final day = DateTime(2026, 10, 14);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          taskUserIdProvider.overrideWithValue('user'),
          checkInRepositoryProvider.overrideWithValue(repo),
        ],
        child: MaterialApp(
          home: Scaffold(body: FocusCurve(date: day)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('No check-in for this day'), findsOneWidget);
    await repo.save(
      'user',
      checkInDate(day),
      DailyCheckIn(sleepMinutes: 480, quality: 5, moods: {'Calm'}),
    );
    await tester.pumpAndSettle();
    expect(find.text('Estimated focus'), findsOneWidget);
    expect(find.textContaining('High energy'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  test('Energy is bounded and moods are averaged; entries round trip', () {
    final low = DailyCheckIn(sleepMinutes: 180, quality: 1, moods: {'Tired'});
    final high = DailyCheckIn(
      sleepMinutes: 480,
      quality: 5,
      moods: {'Calm', 'Energized'},
    );
    expect(low.energy, 'Low');
    expect(high.energy, 'High');
    expect(high.focusAt(11), greaterThan(low.focusAt(11)));
    expect(DailyCheckIn.fromMap(high.toMap()).moods, {'Calm', 'Energized'});
    expect(
      () => DailyCheckIn(sleepMinutes: 480, quality: 3, moods: {}),
      throwsFormatException,
    );
    expect(
      () => DailyCheckIn(sleepMinutes: 1500, quality: 3, moods: {'Calm'}),
      throwsFormatException,
    );
  });
  testWidgets(
    'Multiple moods save and updating replaces the same daily entry',
    (tester) async {
      tester.view.physicalSize = const Size(390, 1500);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repo = MemoryCheckIns();
      addTearDown(repo.changes.close);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            taskUserIdProvider.overrideWithValue('user'),
            checkInRepositoryProvider.overrideWithValue(repo),
          ],
          child: const MaterialApp(home: Scaffold(body: CheckInScreen())),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Good'));
      await tester.tap(find.text('Calm'));
      await tester.tap(find.text('Energized'));
      await tester.ensureVisible(find.text('Save check-in'));
      await tester.tap(find.text('Save check-in'));
      await tester.pumpAndSettle();
      expect(repo.values.values.single.moods, {'Calm', 'Energized'});
      await tester.ensureVisible(find.text('Tired'));
      await tester.tap(find.text('Tired'));
      await tester.ensureVisible(find.text('Save check-in'));
      await tester.tap(find.text('Save check-in'));
      await tester.pumpAndSettle();
      expect(repo.values.length, 1);
      expect(repo.values.values.single.moods, contains('Tired'));
      expect(tester.takeException(), isNull);
    },
  );
}
