import 'dart:async';
import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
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
const qualityOptions = ['Rough', 'Light', 'Okay', 'Good', 'Deep'];

class DailyCheckIn {
  DailyCheckIn({
    required this.sleepMinutes,
    required this.quality,
    required Set<String> moods,
  }) : moods = Set.unmodifiable(moods) {
    if (sleepMinutes < 0 ||
        sleepMinutes > 1440 ||
        quality < 1 ||
        quality > 5 ||
        moods.isEmpty ||
        !moods.every(moodOptions.contains)) {
      throw const FormatException('Invalid check-in');
    }
  }
  final int sleepMinutes;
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
    final mood =
        moods.map((m) => weights[m]!).reduce((a, b) => a + b) / moods.length;
    return .45 * sleep + .35 * ((quality - 1) / 4) + .20 * mood;
  }

  String get energy => score < .45
      ? 'Low'
      : score < .75
      ? 'Medium'
      : 'High';
  // Shared illustrative shape: inputs scale its strength, not the clock time of its peak.
  double focusAt(double hour) =>
      (.15 +
          .55 * math.exp(-math.pow((hour - 11) / 2.5, 2)) +
          .30 * math.exp(-math.pow((hour - 18) / 2.0, 2))) *
      (.35 + .65 * score);
  Map<String, dynamic> toMap() => {
    'sleepMinutes': sleepMinutes,
    'quality': quality,
    'moods': moods.toList(),
    'modelVersion': 1,
  };
  factory DailyCheckIn.fromMap(Map<String, dynamic> data) {
    if (data['sleepMinutes'] is! int ||
        data['quality'] is! int ||
        data['moods'] is! List ||
        !(data['moods'] as List).every((v) => v is String)) {
      throw const FormatException('Invalid check-in');
    }
    return DailyCheckIn(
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
      _doc(user, date).set(entry.toMap()).timeout(const Duration(seconds: 20));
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
  const CheckInScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final date =
        ref.watch(localDateProvider).asData?.value ??
        checkInDate(DateTime.now());
    final user = ref.watch(taskUserIdProvider);
    final entry = ref.watch(checkInProvider(date));
    return Theme(
      data: ThemeData.dark(useMaterial3: true).copyWith(
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFBCA1FF),
          surface: Color(0xFF241D3C),
        ),
      ),
      child: Builder(
        builder: (context) => Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF302052), Color(0xFF100D24)],
            ),
          ),
          child: user == null
              ? const Center(
                  child: Text(
                    'Sign in to save your check-in.',
                    style: TextStyle(color: Colors.white),
                  ),
                )
              : entry.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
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
  late double _minutes = (widget.initial?.sleepMinutes ?? 480).toDouble();
  late int? _quality = widget.initial?.quality;
  late final Set<String> _moods = {...?widget.initial?.moods};
  bool _busy = false;
  String? _message;
  Future<void> _save() async {
    if (_busy) return;
    if (_quality == null || _moods.isEmpty) {
      setState(() => _message = 'Choose sleep quality and at least one mood.');
      return;
    }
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
      await ref
          .read(checkInRepositoryProvider)
          .save(
            widget.user,
            widget.date,
            DailyCheckIn(
              sleepMinutes: _minutes.round(),
              quality: _quality!,
              moods: _moods,
            ),
          );
      if (mounted) {
        setState(
          () => _message = 'Check-in saved. Your energy estimate is updated.',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _message =
              'Saving was not confirmed. Your answers are still here; please retry.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _card(String title, Widget child) => Container(
    margin: const EdgeInsets.only(bottom: 20),
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .07),
      border: Border.all(color: Colors.white24),
      borderRadius: BorderRadius.circular(24),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Color(0xFFD4C8EB),
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 16),
        child,
      ],
    ),
  );
  @override
  Widget build(BuildContext context) => DefaultTextStyle(
    style: const TextStyle(color: Colors.white, fontSize: 16),
    child: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Text(
          'Daily check-in',
          style: TextStyle(color: Color(0xFFCBB8F5)),
        ),
        const SizedBox(height: 20),
        const Text(
          'How did you\nsleep & feel?',
          style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        const Text(
          'Check in to estimate today\'s energy and focus.',
          style: TextStyle(color: Color(0xFFD4C8EB)),
        ),
        const SizedBox(height: 28),
        AbsorbPointer(
          absorbing: _busy,
          child: Column(
            children: [
              _card(
                'HOURS SLEPT',
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_minutes ~/ 60}h ${(_minutes.round() % 60).toString().padLeft(2, '0')}m',
                      style: const TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Slider(
                      value: _minutes,
                      min: 0,
                      max: 1440,
                      divisions: 96,
                      label: '${_minutes ~/ 60}h ${_minutes.round() % 60}m',
                      onChanged: (value) => setState(() => _minutes = value),
                    ),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [Text('0h'), Text('12h'), Text('24h')],
                    ),
                  ],
                ),
              ),
              _card(
                'SLEEP QUALITY',
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (var i = 0; i < 5; i++)
                      ChoiceChip(
                        label: Text(qualityOptions[i]),
                        selected: _quality == i + 1,
                        onSelected: (_) => setState(() => _quality = i + 1),
                      ),
                  ],
                ),
              ),
              _card(
                'HOW YOU FEEL RIGHT NOW',
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final mood in moodOptions)
                      FilterChip(
                        label: Text(mood),
                        selected: _moods.contains(mood),
                        onSelected: (selected) => setState(() {
                          if (selected) {
                            _moods.add(mood);
                          } else {
                            _moods.remove(mood);
                          }
                        }),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (_quality != null && _moods.isNotEmpty)
          _card(
            'ESTIMATED ENERGY',
            Text(
              DailyCheckIn(
                sleepMinutes: _minutes.round(),
                quality: _quality!,
                moods: _moods,
              ).energy,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
          ),
        if (_message != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(_message!),
          ),
        FilledButton(
          onPressed: _busy ? null : _save,
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF8650E8),
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(56),
          ),
          child: Text(_busy ? 'Saving…' : 'Save check-in'),
        ),
      ],
    ),
  );
}

class CheckInSummary extends ConsumerWidget {
  const CheckInSummary({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final date =
        ref.watch(localDateProvider).asData?.value ??
        checkInDate(DateTime.now());
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF21183D),
        borderRadius: BorderRadius.circular(24),
      ),
      child: DefaultTextStyle(
        style: const TextStyle(color: Colors.white, fontSize: 16),
        child: ref
            .watch(checkInProvider(date))
            .when(
              loading: () => const Text('Loading today\'s check-in…'),
              error: (_, _) => TextButton(
                onPressed: () => ref.invalidate(checkInProvider(date)),
                child: const Text(
                  'Could not load check-in. Retry',
                  style: TextStyle(color: Colors.white),
                ),
              ),
              data: (entry) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'YOUR CHECK-IN TODAY',
                    style: TextStyle(
                      color: Color(0xFFCBB8F5),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (entry == null)
                    const Text('How did you sleep and feel today?')
                  else ...[
                    Text(
                      '${entry.sleepMinutes ~/ 60}h ${entry.sleepMinutes % 60}m sleep · ${qualityOptions[entry.quality - 1]}',
                    ),
                    const SizedBox(height: 8),
                    Text(entry.moods.join(' · ')),
                    const SizedBox(height: 8),
                    Text('Estimated energy: ${entry.energy}'),
                  ],
                  TextButton(
                    onPressed: () => context.go('/check-in'),
                    child: Text(
                      entry == null ? 'Check in' : 'Edit check-in',
                      style: const TextStyle(color: Color(0xFFD5C0FF)),
                    ),
                  ),
                ],
              ),
            ),
      ),
    );
  }
}

class FocusCurve extends ConsumerWidget {
  const FocusCurve({super.key, required this.date});
  final DateTime date;
  @override
  Widget build(BuildContext context, WidgetRef ref) => Container(
    padding: const EdgeInsets.all(20),
    margin: const EdgeInsets.symmetric(vertical: 20),
    decoration: BoxDecoration(
      color: const Color(0xFF19132F),
      borderRadius: BorderRadius.circular(24),
    ),
    child: DefaultTextStyle(
      style: const TextStyle(color: Colors.white, fontSize: 14),
      child: ref
          .watch(checkInProvider(checkInDate(date)))
          .when(
            loading: () => const Text('Loading focus estimate…'),
            error: (_, _) => TextButton(
              onPressed: () =>
                  ref.invalidate(checkInProvider(checkInDate(date))),
              child: const Text(
                'Could not load focus estimate. Retry',
                style: TextStyle(color: Colors.white),
              ),
            ),
            data: (entry) => entry == null
                ? const Text(
                    'No check-in for this day. A focus estimate will appear after checking in.',
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Estimated focus',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${entry.energy} energy · based on sleep + mood',
                        style: const TextStyle(color: Color(0xFFD4C8EB)),
                      ),
                      const SizedBox(height: 12),
                      Semantics(
                        label:
                            'Illustrative focus curve. A standard pattern peaks around 11 AM; this timing is not personalized. Estimated energy ${entry.energy}.',
                        child: SizedBox(
                          height: 120,
                          width: double.infinity,
                          child: CustomPaint(painter: _FocusPainter(entry)),
                        ),
                      ),
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('8AM'),
                          Text('11AM'),
                          Text('2PM'),
                          Text('5PM'),
                          Text('8PM'),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Standard daily pattern, adjusted by your check-in. Peak timing is illustrative, not personalized.',
                        style: TextStyle(
                          color: Color(0xFFD4C8EB),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
          ),
    ),
  );
}

class _FocusPainter extends CustomPainter {
  _FocusPainter(this.entry);
  final DailyCheckIn entry;
  @override
  void paint(Canvas canvas, Size size) {
    final peakX = size.width * .25;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width / 6, 0, size.width / 6, size.height),
        const Radius.circular(8),
      ),
      Paint()..color = const Color(0x227F55D9),
    );
    final path = Path();
    for (var i = 0; i <= 120; i++) {
      final x = size.width * i / 120;
      final y = size.height * (1 - entry.focusAt(8 + i / 10));
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    final fill = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x667F55D9), Color(0x007F55D9)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFFC3A6FF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    final label = TextPainter(
      text: const TextSpan(
        text: 'ILLUSTRATIVE PEAK',
        style: TextStyle(color: Color(0xFFE0D2FF), fontSize: 9),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    label.paint(
      canvas,
      Offset(
        (peakX - label.width / 2).clamp(
          0.0,
          math.max(0.0, size.width - label.width),
        ),
        0,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant _FocusPainter oldDelegate) =>
      oldDelegate.entry.score != entry.score;
}
