import 'dart:async';
import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/design_system/lavendays.dart';
import '../../core/widgets/check_in_widgets.dart';
import '../tasks/tasks_provider.dart';

String checkInDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
const moodOptions = [
  'Calm',
  'Energized',
  'Foggy',
  'Stressed',
  'Tired',
  'Motivated',
];
const qualityFaces = ['😫', '🙁', '🙂', '😌', '🤩'];
const moodFaces = ['🧘', '⚡', '☁️', '😣', '🥱', '💪'];
const qualityOptions = ['Rough', 'Light', 'Okay', 'Good', 'Deep'];

class DailyCheckIn {
  DailyCheckIn({
    required this.sleepMinutes,
    this.wakeMinutes,
    this.savedAt,
    required this.quality,
    required Set<String> moods,
  }) : moods = Set.unmodifiable(moods) {
    if ((wakeMinutes != null && (wakeMinutes! < 0 || wakeMinutes! >= 1440)) ||
        sleepMinutes < 0 ||
        sleepMinutes > 1440 ||
        quality < 1 ||
        quality > 5 ||
        !moods.every(moodOptions.contains)) {
      throw const FormatException('Invalid check-in');
    }
  }
  final DateTime? savedAt;
  final int sleepMinutes;
  final int? wakeMinutes;
  final int quality;
  final Set<String> moods;
  // Product heuristic only, not a measurement or a clinical assessment.
  // Mood influence is averaged so selecting more moods does not inflate energy.
  double get score {
    final sleep = (sleepMinutes / 480).clamp(0.0, 1.0);
    const weights = {
      'Calm': .65,
      'Energized': 1.0,
      'Foggy': .2,
      'Stressed': .3,
      'Tired': .1,
      'Motivated': .8,
    };
    if (moods.isEmpty) return (.45 * sleep + .35 * ((quality - 1) / 4)) / .8;
    final mood =
        moods.map((m) => weights[m]!).reduce((a, b) => a + b) / moods.length;
    return .45 * sleep + .35 * ((quality - 1) / 4) + .20 * mood;
  }

  String get energy => score < .45
      ? 'Low'
      : score < .75
      ? 'Medium'
      : 'High';
  // Version 2 product rules, not measured concentration or a clinical model.
  double get wakeHour => (wakeMinutes ?? 0) / 60;
  double get peakHour => wakeHour + 3;
  double get windowHours => energy == 'High'
      ? 2
      : energy == 'Medium'
      ? 1.5
      : 1;
  double get windowStart => peakHour - windowHours / 2;
  double get windowEnd => peakHour + windowHours / 2;
  double focusAt(double hour) {
    if (wakeMinutes == null || hour < wakeHour || hour > wakeHour + 16) {
      return 0;
    }
    final width = windowHours;
    final main = math.exp(-math.pow((hour - peakHour) / width, 2));
    final rebound = math.exp(-math.pow((hour - wakeHour - 10) / 2, 2));
    return (.12 + .65 * main + .22 * rebound) * (.35 + .65 * score);
  }

  Map<String, dynamic> toMap() => {
    'sleepMinutes': sleepMinutes,
    'quality': quality,
    'moods': moods.toList(),
    'modelVersion': wakeMinutes == null ? 1 : 2,
    if (wakeMinutes != null) 'wakeMinutes': wakeMinutes,
  };
  factory DailyCheckIn.fromMap(Map<String, dynamic> data) {
    if (data['sleepMinutes'] is! int ||
        data['quality'] is! int ||
        data['moods'] is! List ||
        !(data['moods'] as List).every((v) => v is String)) {
      throw const FormatException('Invalid check-in');
    }
    if (data['wakeMinutes'] != null && data['wakeMinutes'] is! int) {
      throw const FormatException('Invalid wake-up time');
    }
    return DailyCheckIn(
      savedAt: (data['savedAt'] as Timestamp?)?.toDate(),
      wakeMinutes: data['wakeMinutes'] as int?,
      sleepMinutes: data['sleepMinutes'] as int,
      quality: data['quality'] as int,
      moods: (data['moods'] as List).cast<String>().toSet(),
    );
  }
}

abstract interface class CheckInRepository {
  Stream<DailyCheckIn?> watch(String user, String date);
  Future<void> save(String user, String date, DailyCheckIn entry);
}

class FirestoreCheckIns implements CheckInRepository {
  FirestoreCheckIns(this.db);
  final FirebaseFirestore db;
  DocumentReference<Map<String, dynamic>> _doc(String user, String date) =>
      db.collection('users').doc(user).collection('checkIns').doc(date);
  @override
  Stream<DailyCheckIn?> watch(String user, String date) => _doc(user, date)
      .snapshots()
      .map((doc) => doc.exists ? DailyCheckIn.fromMap(doc.data()!) : null);
  @override
  Future<void> save(String user, String date, DailyCheckIn entry) =>
      _doc(user, date)
          .set({...entry.toMap(), 'savedAt': FieldValue.serverTimestamp()})
          .timeout(const Duration(seconds: 20));
}

final checkInRepositoryProvider = Provider<CheckInRepository>(
  (ref) => FirestoreCheckIns(FirebaseFirestore.instance),
);
final localDateProvider = StreamProvider.autoDispose<String>((ref) async* {
  yield checkInDate(DateTime.now());
  yield* Stream.periodic(
    const Duration(seconds: 30),
    (_) => checkInDate(DateTime.now()),
  ).distinct();
});
final checkInProvider = StreamProvider.autoDispose
    .family<DailyCheckIn?, String>((ref, date) {
      final user = ref.watch(taskUserIdProvider);
      if (user == null) return Stream.value(null);
      return ref.watch(checkInRepositoryProvider).watch(user, date);
    });

class CheckInScreen extends ConsumerWidget {
  const CheckInScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final date =
        ref.watch(localDateProvider).asData?.value ??
        checkInDate(DateTime.now());
    final user = ref.watch(taskUserIdProvider);
    final entry = ref.watch(checkInProvider(date));
    final body = user == null
        ? const Center(
            child: Text(
              'Sign in to save your check-in.',
              style: Lavendays.body,
            ),
          )
        : entry.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => Center(
              child: TextButton(
                onPressed: () => ref.invalidate(checkInProvider(date)),
                child: const Text('Could not load check-in. Retry'),
              ),
            ),
            data: (value) => _CheckInForm(
              key: ValueKey('$user/$date'),
              user: user,
              date: date,
              initial: value,
            ),
          );
    if (embedded) return body;
    return Material(
      color: Lavendays.canvas,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Lavendays.space5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: BackButton(
                  onPressed: () {
                    if (Navigator.of(context).canPop()) {
                      Navigator.of(context).pop();
                    } else {
                      GoRouter.maybeOf(context)?.go('/home');
                    }
                  },
                ),
              ),
              Expanded(child: body),
            ],
          ),
        ),
      ),
    );
  }
}

class _CheckInForm extends ConsumerStatefulWidget {
  const _CheckInForm({
    super.key,
    required this.user,
    required this.date,
    this.initial,
  });

  final String user;
  final String date;
  final DailyCheckIn? initial;

  @override
  ConsumerState<_CheckInForm> createState() => _CheckInFormState();
}

class _CheckInFormState extends ConsumerState<_CheckInForm> {
  static const _wakeStart = 240;
  static const _wakeEnd = 780;
  late double _minutes = (widget.initial?.sleepMinutes ?? 450).toDouble();
  late int? _quality = widget.initial?.quality;
  late int _wakeMinutes = widget.initial?.wakeMinutes ?? 600;
  late int _wakeMinimum = math.min(_wakeStart, _wakeMinutes);
  late int _wakeMaximum = math.max(_wakeEnd, _wakeMinutes);
  late final Set<String> _moods = {...?widget.initial?.moods};
  late bool _editing = widget.initial == null;
  DailyCheckIn? _confirmed;
  int _step = 0;
  bool _busy = false;
  String? _message;

  void _changeStep(int step) => setState(() {
    _step = step;
    _message = null;
  });

  void _continue() {
    if (_busy) return;
    if (_step == 2 && _quality == null) {
      setState(() => _message = 'Choose your sleep quality to continue.');
    } else if (_step < CheckInStepLayout.totalSteps - 1) {
      _changeStep(_step + 1);
    } else {
      _save();
    }
  }

  Future<void> _save() async {
    if (ref.read(taskUserIdProvider) != widget.user ||
        checkInDate(DateTime.now()) != widget.date) {
      setState(
        () => _message = 'The date or account changed. Reopen Check-in.',
      );
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });

    try {
      final entry = DailyCheckIn(
        sleepMinutes: _minutes.round(),
        wakeMinutes: _wakeMinutes,
        quality: _quality!,
        moods: _moods,
        savedAt: DateTime.now(),
      );
      await ref
          .read(checkInRepositoryProvider)
          .save(widget.user, widget.date, entry);
      if (mounted) {
        setState(() {
          _confirmed = entry;
          _editing = false;
        });
      }
    } catch (error) {
      final code = error is FirebaseException
          ? error.code
          : error.runtimeType.toString();
      debugPrint('[CheckIn] Save failed ($code)');
      if (mounted) {
        setState(() {
          _message = switch (error) {
            FirebaseException(code: 'permission-denied') =>
              'Firestore denied this save. Your answers are still here.',
            FirebaseException(code: 'unauthenticated') =>
              'Sign in again to save your check-in.',
            TimeoutException() || FirebaseException(code: 'unavailable') =>
              'Save not confirmed. Check your connection and try again.',
            _ =>
              'Save not confirmed. Your answers are still here. Please retry.',
          };
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  TimeOfDay _time(int minutes) =>
      TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);

  Future<void> _pickWakeTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time(_wakeMinutes),
    );
    if (mounted && picked != null) {
      setState(() {
        _wakeMinutes = picked.hour * 60 + picked.minute;
        _wakeMinimum = math.min(_wakeStart, _wakeMinutes);
        _wakeMaximum = math.max(_wakeEnd, _wakeMinutes);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final saved = widget.initial ?? _confirmed;
    if (!_editing && saved != null) {
      return ListView(
        padding: const EdgeInsets.symmetric(vertical: Lavendays.space3),
        children: [
          CheckInReceipt(
            time: saved.savedAt == null
                ? null
                : TimeOfDay.fromDateTime(
                    saved.savedAt!.toLocal(),
                  ).format(context),
            answers: [
              if (saved.wakeMinutes != null)
                '⏰ Woke ${_time(saved.wakeMinutes!).format(context)}',
              '🛌 ${saved.sleepMinutes ~/ 60}h ${saved.sleepMinutes % 60}m',
              '${qualityFaces[saved.quality - 1]} ${qualityOptions[saved.quality - 1]}',
              if (saved.moods.isNotEmpty)
                '${moodFaces[moodOptions.indexOf(saved.moods.first)]} ${saved.moods.join(', ')}',
            ],
            onEdit: () => setState(() {
              _editing = true;
              _step = 0;
              _minutes = saved.sleepMinutes.toDouble();
              _wakeMinutes = saved.wakeMinutes ?? 600;
              _wakeMinimum = math.min(_wakeStart, _wakeMinutes);
              _wakeMaximum = math.max(_wakeEnd, _wakeMinutes);
              _quality = saved.quality;
              _moods
                ..clear()
                ..addAll(saved.moods);
            }),
          ),
          const SizedBox(height: Lavendays.space4),
          FocusCurve(date: DateTime.parse(widget.date), saved: saved),
        ],
      );
    }
    final sleepMin = math.min(180, widget.initial?.sleepMinutes ?? 180);
    final sleepMax = math.max(660, widget.initial?.sleepMinutes ?? 660);
    final standardSleep = sleepMin == 180 && sleepMax == 660;
    final standardWakeRange =
        _wakeMinimum == _wakeStart && _wakeMaximum == _wakeEnd;
    final (icon, title, description, input) = switch (_step) {
      0 => (
        '⏰',
        'When did you wake up?',
        'Your focus curve starts here.',
        CheckInTimeSlider(
          readout: _time(_wakeMinutes).format(context),
          value: _wakeMinutes.toDouble(),
          minimum: _wakeMinimum.toDouble(),
          maximum: _wakeMaximum.toDouble(),
          divisions: standardWakeRange ? 36 : _wakeMaximum - _wakeMinimum,
          labels: standardWakeRange
              ? [
                  for (final hour in [4, 7, 10, 13]) _hourLabel(context, hour),
                ]
              : [
                  _time(_wakeMinimum).format(context),
                  _time(_wakeMaximum).format(context),
                ],
          onChanged: (value) => setState(() => _wakeMinutes = value.round()),
          onReadoutTap: _pickWakeTime,
        ),
      ),
      1 => (
        '🛌',
        'How long did you sleep?',
        'Your best guess for last night.',
        CheckInTimeSlider(
          readout:
              '${_minutes ~/ 60} h ${(_minutes.round() % 60).toString().padLeft(2, '0')} m',
          value: _minutes,
          minimum: sleepMin.toDouble(),
          maximum: sleepMax.toDouble(),
          divisions: standardSleep ? 16 : sleepMax - sleepMin,
          labels: standardSleep
              ? const ['3h', '5h', '7h', '9h', '11h']
              : [
                  for (final m in [sleepMin, sleepMax])
                    '${m ~/ 60}h ${m % 60}m',
                ],
          onChanged: (value) => setState(() => _minutes = value),
        ),
      ),
      2 => (
        '🌙',
        'How well did you sleep?',
        null,
        CheckInChoices(
          labels: qualityOptions.reversed.toList(),
          faces: qualityFaces.reversed.toList(),
          selected: {if (_quality != null) qualityOptions[_quality! - 1]},
          onTap: (label) => setState(() {
            _quality = qualityOptions.indexOf(label) + 1;
            _message = null;
          }),
        ),
      ),
      _ => (
        '💭',
        'How do you feel right now?',
        'Pick any that fit, or skip.',
        CheckInChoices(
          labels: moodOptions,
          faces: moodFaces,
          grid: true,
          selected: _moods,
          onTap: _busy
              ? null
              : (m) => setState(() {
                  if (!_moods.remove(m)) _moods.add(m);
                }),
        ),
      ),
    };

    return CheckInStepLayout(
      key: ValueKey(_step),
      step: _step,
      icon: icon,
      title: title,
      description: description,
      onContinue: _continue,
      onBack: _step > 0 ? () => _changeStep(_step - 1) : null,
      message: _message,
      saving: _busy,
      child: input,
    );
  }

  String _hourLabel(BuildContext context, int hour) {
    final localizations = MaterialLocalizations.of(context);
    final time = TimeOfDay(hour: hour, minute: 0);
    if (MediaQuery.alwaysUse24HourFormatOf(context)) {
      return time.format(context);
    }
    final period = time.period == DayPeriod.am
        ? localizations.anteMeridiemAbbreviation
        : localizations.postMeridiemAbbreviation;
    return '${localizations.formatDecimal(time.hourOfPeriod)} $period';
  }
}

final focusClockProvider = StreamProvider.autoDispose<DateTime>((ref) async* {
  yield DateTime.now();
  yield* Stream.periodic(const Duration(seconds: 30), (_) => DateTime.now());
});
String focusTime(BuildContext context, double hour) {
  final minutes = (hour * 60).round();
  final clock = TimeOfDay(
    hour: (minutes ~/ 60) % 24,
    minute: minutes % 60,
  ).format(context);
  return minutes >= 1440 ? '$clock (+1 day)' : clock;
}

class FocusCurve extends ConsumerWidget {
  const FocusCurve({super.key, required this.date, this.saved});
  final DateTime date;
  final DailyCheckIn? saved;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(focusClockProvider).asData?.value ?? DateTime.now();
    final key = checkInDate(date);
    Widget chart(DailyCheckIn? entry) {
      if (entry == null) {
        return const Text(
          'No check-in for this day. A focus estimate will appear after checking in.',
        );
      }
      if (entry.wakeMinutes == null) {
        return const Text(
          'Add wake-up time to this day’s check-in to see a focus estimate.',
        );
      }
      final start = entry.wakeHour;
      final elapsed = key == checkInDate(now)
          ? now.hour + now.minute / 60 - start
          : null;
      final current = elapsed?.clamp(0.0, 16.0) ?? 0.0;
      final samples = [
        for (int i = 0; i <= 192; i++) entry.focusAt(start + i / 12),
      ];
      final first = (current * 12).ceil();
      final upcoming = current < 16;
      int peak = upcoming ? first : 0;
      for (int i = peak + 1; i < samples.length; i++) {
        if (samples[i] > samples[peak]) peak = i;
      }
      final from = math.max(current, math.min(15.0, peak / 12 - .5));
      String clock(double offset) => focusTime(context, start + offset);
      return FocusCard(
        samples: samples,
        peak: peak,
        now: elapsed == null ? null : current / 16,
        start: clock(0),
        end: clock(16).replaceFirst(' (+1 day)', ''),
        energy: entry.energy,
        window: saved == null
            ? 'Recommended focus window: ${clock(entry.windowStart - start)} – ${clock(entry.windowEnd - start)}'
            : !upcoming
            ? 'Today’s focus window has ended'
            : 'Next best ${clock(from)}–${clock(math.min(16, from + 1))}',
        showNow: elapsed != null && elapsed >= 0 && elapsed <= 16,
        history: saved == null,
      );
    }

    if (saved != null) return chart(saved);
    return ref
        .watch(checkInProvider(key))
        .when(
          data: chart,
          loading: () => const Text('Loading focus estimate…'),
          error: (_, _) => TextButton(
            onPressed: () => ref.invalidate(checkInProvider(key)),
            child: const Text('Could not load focus estimate. Retry'),
          ),
        );
  }
}
