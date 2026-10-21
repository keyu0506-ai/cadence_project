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
    this.wakeMinutes,
    required this.quality,
    required Set<String> moods,
  }) : moods = Set.unmodifiable(moods) {
    if ((wakeMinutes != null && (wakeMinutes! < 0 || wakeMinutes! >= 1440)) ||
        sleepMinutes < 0 ||
        sleepMinutes > 1440 ||
        quality < 1 ||
        quality > 5 ||
        moods.isEmpty ||
        !moods.every(moodOptions.contains)) {
      throw const FormatException('Invalid check-in');
    }
  }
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
            gradient: RadialGradient(
              center: Alignment(-.8, -.9),
              radius: 1.2,
              colors: [Color(0xFF3C2B66), Color(0xFF141127)],
              stops: [.0, .65],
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
  late int? _wakeMinutes = widget.initial?.wakeMinutes;
  late final Set<String> _moods = {...?widget.initial?.moods};
  bool _busy = false;
  String? _message;
  Future<void> _save() async {
    if (_busy) return;
    if (_quality == null || _moods.isEmpty || _wakeMinutes == null) {
      setState(
        () => _message =
            'Choose wake-up time, sleep quality and at least one mood.',
      );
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
              wakeMinutes: _wakeMinutes,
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

  static const _muted = Color(0xFFBBB5CC);
  static const _accent = Color(0xFFBCA3FF);
  static const _gradient = LinearGradient(
    colors: [Color(0xFFA98AF7), Color(0xFF7229DB)],
  );

  Widget _card(String title, IconData icon, Widget child) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 24),
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: .08),
          Colors.white.withValues(alpha: .05),
        ],
      ),
      border: Border.all(color: Colors.white.withValues(alpha: .13)),
      borderRadius: BorderRadius.circular(28),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: _accent, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: _muted,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        child,
      ],
    ),
  );

  Widget _qualityTile(int index) {
    final selected = _quality == index + 1;
    return Semantics(
      selected: selected,
      button: true,
      label: 'Sleep quality: ${qualityOptions[index]}',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(21),
          onTap: () => setState(() => _quality = index + 1),
          child: Ink(
            decoration: BoxDecoration(
              gradient: selected
                  ? const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF52426F), Color(0xFF372459)],
                    )
                  : null,
              color: selected ? null : Colors.white.withValues(alpha: .055),
              border: Border.all(
                color: selected ? _accent : Colors.white.withValues(alpha: .12),
              ),
              borderRadius: BorderRadius.circular(21),
            ),
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 2),
            child: Column(
              children: [
                Text(
                  ['😴', '🙁', '🙂', '😌', '🤩'][index],
                  style: const TextStyle(fontSize: 25),
                ),
                const SizedBox(height: 10),
                Text(
                  qualityOptions[index],
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : _muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _moodChip(String mood) {
    final selected = _moods.contains(mood);
    final color = switch (mood) {
      'Calm' => const Color(0xFF3DD4BE),
      'Energized' => const Color(0xFFFF7399),
      _ => _accent,
    };
    final icon = switch (mood) {
      'Calm' => Icons.eco_rounded,
      'Energized' => Icons.bolt_rounded,
      'Foggy' => Icons.cloud_rounded,
      'Stressed' => Icons.local_fire_department_rounded,
      'Tired' => Icons.sentiment_very_dissatisfied_rounded,
      _ => Icons.track_changes_rounded,
    };
    return FilterChip(
      showCheckmark: false,
      avatar: Icon(icon, size: 18, color: selected ? Colors.white : _muted),
      label: Text(mood),
      selected: selected,
      labelStyle: TextStyle(
        color: selected ? Colors.white : _muted,
        fontSize: 15,
        fontWeight: FontWeight.w700,
      ),
      backgroundColor: Colors.white.withValues(alpha: .06),
      selectedColor: color.withValues(alpha: .16),
      side: BorderSide(
        color: selected ? color : Colors.white.withValues(alpha: .13),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      onSelected: (value) => setState(() {
        if (value) {
          _moods.add(mood);
        } else {
          _moods.remove(mood);
        }
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final energy = _quality != null && _moods.isNotEmpty
        ? DailyCheckIn(
            sleepMinutes: _minutes.round(),
            quality: _quality!,
            moods: _moods,
          ).energy
        : null;
    return DefaultTextStyle(
      style: const TextStyle(color: Colors.white, fontSize: 16, height: 1.4),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton.filled(
                tooltip: 'Back to Home',
                onPressed: _busy ? null : () => context.go('/home'),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white.withValues(alpha: .09),
                  foregroundColor: Colors.white,
                  fixedSize: const Size(50, 50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              const Text(
                'Daily check-in',
                style: TextStyle(
                  color: _muted,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .09),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.dark_mode_rounded, color: _accent),
              ),
            ],
          ),
          const SizedBox(height: 26),
          const Text.rich(
            TextSpan(
              children: [
                TextSpan(text: 'How did you\n'),
                TextSpan(
                  text: 'sleep & feel?',
                  style: TextStyle(color: Color(0xFFC5B5FF)),
                ),
              ],
            ),
            style: TextStyle(
              fontSize: 34,
              height: 1.14,
              fontWeight: FontWeight.w900,
              letterSpacing: -1.1,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Takes 15 seconds. Your answers help estimate today’s energy and focus.',
            style: TextStyle(color: _muted, fontSize: 17, height: 1.55),
          ),
          const SizedBox(height: 30),
          AbsorbPointer(
            absorbing: _busy,
            child: Column(
              children: [
                _card(
                  'HOURS SLEPT',
                  Icons.bed_rounded,
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(text: '${_minutes ~/ 60}'),
                            const TextSpan(
                              text: 'h ',
                              style: TextStyle(fontSize: 20, color: _muted),
                            ),
                            TextSpan(
                              text: (_minutes.round() % 60).toString().padLeft(
                                2,
                                '0',
                              ),
                            ),
                            const TextSpan(
                              text: 'm',
                              style: TextStyle(fontSize: 20, color: _muted),
                            ),
                          ],
                        ),
                        style: const TextStyle(
                          fontSize: 48,
                          height: 1.1,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Your sleep duration · Entered manually',
                        style: TextStyle(color: _muted, fontSize: 14),
                      ),
                      const SizedBox(height: 12),
                      SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          trackHeight: 10,
                          thumbColor: Colors.white,
                          activeTrackColor: _accent,
                          inactiveTrackColor: const Color(0xFF4B435D),
                          activeTickMarkColor: Colors.transparent,
                          inactiveTickMarkColor: Colors.transparent,
                          thumbShape: const RoundSliderThumbShape(
                            enabledThumbRadius: 15,
                          ),
                          overlayShape: const RoundSliderOverlayShape(
                            overlayRadius: 22,
                          ),
                        ),
                        child: Slider(
                          value: _minutes,
                          min: 0,
                          max: 1440,
                          divisions: 96,
                          label: '${_minutes ~/ 60}h ${_minutes.round() % 60}m',
                          onChanged: (v) => setState(() => _minutes = v),
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          for (final label in ['0h', '6h', '12h', '18h', '24h'])
                            Text(
                              label,
                              style: TextStyle(color: _muted, fontSize: 12),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                _card(
                  'WAKE-UP TIME',
                  Icons.alarm_rounded,
                  OutlinedButton.icon(
                    icon: const Icon(Icons.schedule),
                    label: Text(
                      _wakeMinutes == null
                          ? 'Choose wake-up time'
                          : TimeOfDay(
                              hour: _wakeMinutes! ~/ 60,
                              minute: _wakeMinutes! % 60,
                            ).format(context),
                    ),
                    onPressed: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay(
                          hour: (_wakeMinutes ?? 420) ~/ 60,
                          minute: (_wakeMinutes ?? 420) % 60,
                        ),
                      );
                      if (mounted && picked != null) {
                        setState(
                          () => _wakeMinutes = picked.hour * 60 + picked.minute,
                        );
                      }
                    },
                  ),
                ),
                _card(
                  'SLEEP QUALITY',
                  Icons.star_rounded,
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final columns =
                          constraints.maxWidth >= 290 &&
                              MediaQuery.textScalerOf(context).scale(11) < 16
                          ? 5
                          : 3;
                      return Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          for (var i = 0; i < 5; i++)
                            SizedBox(
                              width:
                                  (constraints.maxWidth - (columns - 1) * 10) /
                                  columns,
                              child: _qualityTile(i),
                            ),
                        ],
                      );
                    },
                  ),
                ),
                _card(
                  'HOW YOU FEEL RIGHT NOW',
                  Icons.favorite_rounded,
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [for (final mood in moodOptions) _moodChip(mood)],
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF30264B), Color(0xFF211B36)],
              ),
              border: Border.all(color: const Color(0xFF67518F)),
              borderRadius: BorderRadius.circular(26),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    gradient: _gradient,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.auto_fix_high_rounded,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        energy == null
                            ? 'Your daily focus estimate'
                            : '$energy estimated energy',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Save your check-in to update your energy estimate and focus curve in Smart Plan.',
                        style: TextStyle(
                          color: _muted,
                          fontSize: 14,
                          height: 1.6,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 26),
          if (_message != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(_message!),
            ),
          Container(
            decoration: BoxDecoration(
              gradient: _gradient,
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x447A31DF),
                  blurRadius: 28,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            child: FilledButton.icon(
              onPressed: _busy ? null : _save,
              icon: _busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check_rounded),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.transparent,
                disabledBackgroundColor: Colors.transparent,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(70),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                textStyle: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              label: Text(_busy ? 'Saving…' : 'Save check-in'),
            ),
          ),
        ],
      ),
    );
  }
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
  const FocusCurve({super.key, required this.date});
  final DateTime date;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(focusClockProvider).asData?.value ?? DateTime.now();
    return Container(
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
              data: (entry) {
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
                final end = start + 16;
                final current = checkInDate(now) == checkInDate(date)
                    ? now.hour + now.minute / 60
                    : null;
                final nowOnChart =
                    current != null && current >= start && current <= end
                    ? current
                    : null;
                return Column(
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
                      '${entry.energy} energy · based on your check-in',
                      style: const TextStyle(color: Color(0xFFD4C8EB)),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Recommended focus window: ${focusTime(context, entry.windowStart)} – ${focusTime(context, entry.windowEnd)}',
                    ),
                    const SizedBox(height: 16),
                    Semantics(
                      label:
                          'Estimated focus. Recommended window ${focusTime(context, entry.windowStart)} to ${focusTime(context, entry.windowEnd)}. ${nowOnChart == null ? "" : "Now: ${focusTime(context, nowOnChart)}."}',
                      child: SizedBox(
                        height: 140,
                        width: double.infinity,
                        child: CustomPaint(
                          painter: _FocusPainter(entry, nowOnChart),
                        ),
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        for (final hour in [start, start + 8, end])
                          Flexible(
                            child: Text(
                              focusTime(context, hour),
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFFD4C8EB),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Wake-up anchors the peak about 3 hours later. ${entry.energy} estimated energy suggests a ${entry.windowHours == 1.5 ? "90-minute" : "${entry.windowHours.toInt()}-hour"} window. A rule-based suggestion, not measured concentration.',
                      style: const TextStyle(
                        color: Color(0xFFD4C8EB),
                        fontSize: 12,
                      ),
                    ),
                    if (current != null && nowOnChart == null)
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text(
                          'Current time is outside this wake-day chart.',
                          style: TextStyle(
                            color: Color(0xFFD4C8EB),
                            fontSize: 12,
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
      ),
    );
  }
}

class _FocusPainter extends CustomPainter {
  _FocusPainter(this.entry, this.nowHour);
  final DailyCheckIn entry;
  final double? nowHour;
  @override
  void paint(Canvas canvas, Size size) {
    double x(double hour) => size.width * (hour - entry.wakeHour) / 16;
    double y(double hour) =>
        22 + (size.height - 24) * (1 - entry.focusAt(hour));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(
          x(entry.windowStart),
          20,
          x(entry.windowEnd),
          size.height,
        ),
        const Radius.circular(8),
      ),
      Paint()..color = const Color(0x447F55D9),
    );
    final path = Path();
    for (var i = 0; i <= 160; i++) {
      final hour = entry.wakeHour + i / 10;
      if (i == 0) {
        path.moveTo(x(hour), y(hour));
      } else {
        path.lineTo(x(hour), y(hour));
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
    if (nowHour != null) {
      final position = x(nowHour!);
      canvas.drawLine(
        Offset(position, 20),
        Offset(position, size.height),
        Paint()
          ..color = const Color(0xFF7DE6D3)
          ..strokeWidth = 1.5,
      );
      canvas.drawCircle(
        Offset(position, y(nowHour!)),
        4,
        Paint()..color = const Color(0xFF7DE6D3),
      );
      final label = TextPainter(
        text: const TextSpan(
          text: 'Now',
          style: TextStyle(
            color: Color(0xFF7DE6D3),
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(
        canvas,
        Offset(
          (position - label.width / 2).clamp(
            0.0,
            math.max(0.0, size.width - label.width),
          ),
          0,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _FocusPainter old) =>
      old.entry.score != entry.score ||
      old.entry.wakeMinutes != entry.wakeMinutes ||
      old.nowHour != nowHour;
}
