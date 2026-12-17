const maxEstimatedMinutes = 10080;
int? parseEstimatedMinutes(Object? value) {
  if (value == null) return null;
  if (value is! int || value < 1 || value > maxEstimatedMinutes) {
    throw const FormatException(
      'Estimated duration must be 1–10080 whole minutes.',
    );
  }
  return value;
}

String? validateDuration(String? value) {
  if (value == null || value.trim().isEmpty) return null;
  final minutes = int.tryParse(value.trim());
  return minutes == null || minutes < 1 || minutes > maxEstimatedMinutes
      ? 'Enter 1–10080 whole minutes, or leave blank'
      : null;
}

String formatDuration(int? minutes) {
  if (minutes == null) return 'Duration not estimated';
  if (minutes < 60) return '$minutes min';
  return '${minutes ~/ 60} hr${minutes % 60 == 0 ? "" : " ${minutes % 60} min"}';
}

enum TaskDifficulty { easy, medium, difficult }

TaskDifficulty parseDifficulty(Object? value) {
  if (value == null) return TaskDifficulty.medium;
  for (final difficulty in TaskDifficulty.values) {
    if (difficulty.name == value) return difficulty;
  }
  throw const FormatException('Invalid task difficulty.');
}

DateTime taskDate(DateTime date) => DateTime(date.year, date.month, date.day);

String taskDateKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

class TaskDraft {
  const TaskDraft({
    required this.id,
    required this.title,
    this.dueDate,
    this.notes,
    this.subject,
    this.difficulty = TaskDifficulty.medium,
    this.isCompleted = false,
    this.estimatedMinutes,
  });
  final String id;
  final String title;
  final DateTime? dueDate;
  final String? notes;
  final String? subject;
  final TaskDifficulty difficulty;
  final bool isCompleted;
  final int? estimatedMinutes;

  Task confirm() {
    if (title.trim().isEmpty || dueDate == null) {
      throw StateError('A title and due date are required.');
    }
    return Task(
      id: id,
      title: title.trim(),
      dueDate: dueDate!,
      notes: notes,
      subject: subject,
      difficulty: difficulty,
      isCompleted: false,
      estimatedMinutes: estimatedMinutes,
    );
  }
}

class Task {
  Task({
    required this.id,
    required String title,
    required DateTime dueDate,
    DateTime? workDate,
    String? notes,
    String? subject,
    this.difficulty = TaskDifficulty.medium,
    this.isCompleted = false,
    this.estimatedMinutes,
  }) : title = title.trim(),
       dueDate = taskDate(dueDate),
       workDate = workDate == null ? null : taskDate(workDate),
       notes = notes == null || notes.trim().isEmpty ? null : notes.trim(),
       subject = subject == null || subject.trim().isEmpty
           ? null
           : subject.trim() {
    parseEstimatedMinutes(estimatedMinutes);
    if (this.title.isEmpty) throw ArgumentError('A title is required.');
  }
  final String id;
  final String title;
  final DateTime dueDate;
  final DateTime? workDate;
  final String? notes;
  final String? subject;
  final TaskDifficulty difficulty;
  final bool isCompleted;
  final int? estimatedMinutes;
  Map<String, dynamic> toMap() => {
    'title': title,
    'dueDate': taskDateKey(dueDate),
    if (workDate != null) 'workDate': taskDateKey(workDate!),
    'notes': notes,
    'subject': subject,
    'difficulty': difficulty.name,
    'isCompleted': isCompleted,
    'estimatedMinutes': estimatedMinutes,
  };

  factory Task.fromMap(String id, Map<String, dynamic> data) {
    final title = data['title'];
    final date = data['dueDate'];
    final work = data['workDate'];
    final workDate = work is String ? DateTime.tryParse(work) : null;
    if (work != null && (workDate == null || taskDateKey(workDate) != work)) {
      throw const FormatException('Invalid work date.');
    }
    final notes = data['notes'];
    final subject = data['subject'];
    final difficulty = parseDifficulty(data['difficulty']);
    final completed = data['isCompleted'] ?? false;
    if (completed is! bool) {
      throw const FormatException('Invalid completion status.');
    }
    if (title is! String ||
        title.trim().isEmpty ||
        date is! String ||
        !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(date) ||
        (notes != null && notes is! String) ||
        (subject != null && subject is! String)) {
      throw const FormatException('Invalid saved task.');
    }
    final parsed = DateTime.tryParse(date);
    if (parsed == null) throw const FormatException('Invalid task date.');
    final task = Task(
      id: id,
      title: title,
      dueDate: parsed,
      workDate: workDate,
      notes: notes as String?,
      subject: subject as String?,
      difficulty: difficulty,
      isCompleted: completed,
      estimatedMinutes: parseEstimatedMinutes(data['estimatedMinutes']),
    );
    if (task.toMap()['dueDate'] != date) {
      throw const FormatException('Invalid task date.');
    }
    return task;
  }
}
