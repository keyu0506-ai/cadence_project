import 'dart:async';
import 'package:cadence_project/core/design_system/lavendays.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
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
    if (fail) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
      );
    }
    values['$user/$date'] = entry;
    changes.add(null);
  }
}

void main() {
  test(
    'Wake time shifts windows and supports midnight crossing and legacy data',
    () {
      final morning = DailyCheckIn(
        sleepMinutes: 480,
        quality: 5,
        moods: {'Energized'},
        wakeMinutes: 420,
      );
      final night = DailyCheckIn(
        sleepMinutes: 480,
        quality: 5,
        moods: {'Energized'},
        wakeMinutes: 1380,
      );
      expect(morning.windowStart, 9);
      expect(morning.windowEnd, 11);
      expect(night.peakHour, 26);
      expect(night.focusAt(26), morning.focusAt(10));
      expect(DailyCheckIn.fromMap(night.toMap()).wakeMinutes, 1380);
      expect(
        DailyCheckIn.fromMap({
          'sleepMinutes': 480,
          'quality': 3,
          'moods': ['Calm'],
          'modelVersion': 1,
        }).wakeMinutes,
        isNull,
      );
      expect(
        () => DailyCheckIn(
          sleepMinutes: 480,
          quality: 3,
          moods: {'Calm'},
          wakeMinutes: 1440,
        ),
        throwsFormatException,
      );
      final low = DailyCheckIn(
        sleepMinutes: 180,
        quality: 1,
        moods: {'Tired'},
        wakeMinutes: 420,
      );
      expect(low.windowHours, 1);
    },
  );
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
      DailyCheckIn(
        sleepMinutes: 480,
        wakeMinutes: 420,
        quality: 5,
        moods: {'Calm'},
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Estimated focus'), findsOneWidget);
    expect(find.textContaining('High energy'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  test('Energy is bounded and moods are averaged; entries round trip', () {
    final low = DailyCheckIn(
      sleepMinutes: 180,
      wakeMinutes: 420,
      quality: 1,
      moods: {'Tired'},
    );
    final high = DailyCheckIn(
      sleepMinutes: 480,
      wakeMinutes: 420,
      quality: 5,
      moods: {'Calm', 'Energized'},
    );
    expect(low.energy, 'Low');
    expect(high.energy, 'High');
    expect(high.focusAt(11), greaterThan(low.focusAt(11)));
    expect(DailyCheckIn.fromMap(high.toMap()).moods, {'Calm', 'Energized'});
    expect(
      DailyCheckIn(
        sleepMinutes: 480,
        wakeMinutes: 420,
        quality: 3,
        moods: {},
      ).score,
      closeTo(.78125, .00001),
    );
    expect(
      () => DailyCheckIn(sleepMinutes: 1500, quality: 3, moods: {'Calm'}),
      throwsFormatException,
    );
  });
  testWidgets(
    'Multiple moods save and updating replaces the same daily entry',
    (tester) async {
      tester.view.physicalSize = const Size(390, 850);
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
      expect(find.text('When did you wake up?'), findsOneWidget);
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('How long did you sleep?'), findsOneWidget);
      final back = find.byIcon(Icons.chevron_left_rounded);
      expect(
        tester.getCenter(back).dy,
        lessThan(tester.getCenter(find.text('🛌')).dy),
      );
      await tester.tap(back);
      await tester.pumpAndSettle();
      expect(find.text('When did you wake up?'), findsOneWidget);
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('How well did you sleep?'), findsOneWidget);
      await tester.tap(find.text('Good'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('How do you feel right now?'), findsOneWidget);

      await tester.tap(find.text('Calm'));
      await tester.tap(find.text('Energized'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Save check-in'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Save check-in'));
      await tester.pumpAndSettle();
      expect(repo.values.values.single.moods, {'Calm', 'Energized'});
      expect(find.text('Your focus curve'), findsOneWidget);
      expect(find.textContaining('Calm, Energized'), findsOneWidget);
      await tester.tap(find.text('Edit answers'));
      await tester.pumpAndSettle();
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
      }
      await tester.scrollUntilVisible(
        find.text('Tired'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Tired'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Save check-in'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      repo.fail = true;
      await tester.tap(find.text('Save check-in'));
      await tester.pumpAndSettle();
      final error = find.textContaining('Firestore denied');
      expect(tester.widget<Text>(error).style?.color, Lavendays.errorInk);
      expect(repo.values.values.single.moods, {'Calm', 'Energized'});
      repo.fail = false;
      await tester.ensureVisible(find.text('Save check-in'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save check-in'));
      await tester.pumpAndSettle();
      expect(error, findsNothing);
      expect(repo.values.length, 1);
      expect(repo.values.values.single.moods, contains('Tired'));
      await tester.tap(find.text('Edit answers'));
      await tester.pumpAndSettle();
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
      }
      for (final mood in ['Calm', 'Energized', 'Tired']) {
        await tester.tap(find.text(mood));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Save check-in'));
      await tester.pumpAndSettle();
      expect(repo.values.values.single.moods, isEmpty);
      expect(find.text('Your focus curve'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
