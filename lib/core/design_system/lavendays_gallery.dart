import 'package:flutter/material.dart' hide TextField;

import 'lavendays.dart';
import '../widgets/lavendays_widgets.dart';

class LavendaysGallery extends StatefulWidget {
  const LavendaysGallery({super.key});

  static const path = '/design-system';

  @override
  State<LavendaysGallery> createState() => _LavendaysGalleryState();
}

class _LavendaysGalleryState extends State<LavendaysGallery> {
  final _taskName = TextEditingController(text: 'Project planning');
  final _dates = List.generate(5, (index) => DateTime(2026, 11, 30 + index));
  DateTime _selectedDate = DateTime(2026, 12, 2);
  bool _completed = false;
  bool _validate = false;
  int _destination = 0;

  @override
  void dispose() {
    _taskName.dispose();
    super.dispose();
  }

  void _preview(String title, String description) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title, style: Lavendays.headline),
        content: Text(description),
        actions: [
          Button(
            label: 'Close',
            variant: ButtonVariant.text,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gutter = MediaQuery.sizeOf(context).width < 360
        ? Lavendays.space4
        : Lavendays.space5;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                gutter,
                Lavendays.space6,
                gutter,
                Lavendays.space6,
              ),
              children: [
                const ScreenHeader(
                  title: 'Today',
                  subtitle: 'Wednesday, December 2',
                ),
                const SummaryStrip(
                  stats: [
                    (
                      icon: Icons.timer_outlined,
                      label: '3 priorities',
                      onTap: null,
                    ),
                    (
                      icon: Icons.calendar_today_outlined,
                      label: '2h free',
                      onTap: null,
                    ),
                  ],
                ),
                const SizedBox(height: Lavendays.space3),
                UpNextCard(
                  title: 'Deep work',
                  time: '9:00',
                  onTap: () => _preview('Deep work', 'Starts at 9:00.'),
                ),
                const SizedBox(height: Lavendays.space3),
                const AgendaList(
                  entries: [
                    (title: 'Team check-in', time: '10:30'),
                    (title: 'Break', time: '11:00'),
                    (title: 'Project planning', time: '11:30'),
                  ],
                ),
                const SizedBox(height: Lavendays.space3),
                SuggestionCard(
                  question: 'Move planning to 1:00 PM?',
                  actionLabel: 'Review plan',
                  onReview: () => _preview(
                    'Review plan',
                    'Project planning would move from 11:30 AM to 1:00 PM.',
                  ),
                ),
                const SizedBox(height: Lavendays.space6),
                const _SectionTitle('Date selection'),
                DateStrip(
                  dates: _dates,
                  selectedDate: _selectedDate,
                  onChanged: (date) => setState(() => _selectedDate = date),
                ),
                const SizedBox(height: Lavendays.space6),
                const _SectionTitle('Task row'),
                TaskRow(
                  title: 'Project planning',
                  time: '11:30',
                  checked: _completed,
                  onChanged: (value) => setState(() => _completed = value),
                ),
                const SizedBox(height: Lavendays.space6),
                const _SectionTitle('Text field'),
                TextField(
                  label: 'Task name',
                  controller: _taskName,
                  onChanged: (_) => setState(() => _validate = true),
                  error: _validate && _taskName.text.trim().isEmpty
                      ? 'Add a name for this task.'
                      : null,
                ),
                const SizedBox(height: Lavendays.space6),
                const _SectionTitle('Status'),
                const Wrap(
                  spacing: Lavendays.space2,
                  runSpacing: Lavendays.space2,
                  children: [
                    StatusChip(tone: StatusTone.success, label: 'Completed'),
                    StatusChip(tone: StatusTone.warning, label: 'Conflict'),
                    StatusChip(tone: StatusTone.error, label: 'Error'),
                  ],
                ),
                const SizedBox(height: Lavendays.space6),
                const _SectionTitle('Buttons'),
                Wrap(
                  spacing: Lavendays.space2,
                  runSpacing: Lavendays.space2,
                  children: [
                    Button(
                      label: 'View calendar',
                      variant: ButtonVariant.secondary,
                      onPressed: () => setState(() => _destination = 1),
                    ),
                    Button(
                      label: 'Clear name',
                      variant: ButtonVariant.text,
                      onPressed: () => setState(() {
                        _taskName.clear();
                        _validate = true;
                      }),
                    ),
                    const Button(label: 'Save task'),
                    const Button(label: 'Saving…', loading: true),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: BottomNav(
        selectedIndex: _destination,
        onSelected: (index) => setState(() => _destination = index),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Lavendays.space3),
    child: Semantics(
      header: true,
      child: Text(title, style: Lavendays.section),
    ),
  );
}
