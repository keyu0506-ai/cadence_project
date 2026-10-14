enum TaskDifficulty { easy, medium, difficult }

TaskDifficulty parseDifficulty(Object? value) {
  if (value == null) return TaskDifficulty.medium;
  for (final difficulty in TaskDifficulty.values) {
    if (difficulty.name == value) return difficulty;
  }
  throw const FormatException('Invalid task difficulty.');
}

DateTime taskDate(DateTime date) => DateTime(date.year, date.month, date.day);

class TaskDraft {
  const TaskDraft({
    required this.id,
    required this.title,
    this.dueDate,
    this.notes,
    this.subject,
    this.difficulty = TaskDifficulty.medium,
    this.isCompleted = false,
  });
  final String id;
  final String title;
  final DateTime? dueDate;
  final String? notes;
  final String? subject;
  final TaskDifficulty difficulty;
  final bool isCompleted;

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
    );
  }
}

class Task {
  Task({
    required this.id,
    required String title,
    required DateTime dueDate,
    String? notes,
    String? subject,
    this.difficulty = TaskDifficulty.medium,
    this.isCompleted = false,
  }) : title = title.trim(),
       dueDate = taskDate(dueDate),
       notes = notes == null || notes.trim().isEmpty ? null : notes.trim(),
       subject = subject == null || subject.trim().isEmpty
           ? null
           : subject.trim() {
    if (this.title.isEmpty) throw ArgumentError('A title is required.');
  }
  final String id;
  final String title;
  final DateTime dueDate;
  final String? notes;
  final String? subject;
  final TaskDifficulty difficulty;
  final bool isCompleted;
  Map<String, dynamic> toMap() => {
    'title': title,
    'dueDate':
        '${dueDate.year.toString().padLeft(4, '0')}-${dueDate.month.toString().padLeft(2, '0')}-${dueDate.day.toString().padLeft(2, '0')}',
    'notes': notes,
    'subject': subject,
    'difficulty': difficulty.name,
    'isCompleted': isCompleted,
  };

  factory Task.fromMap(String id, Map<String, dynamic> data) {
    final title = data['title'];
    final date = data['dueDate'];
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
      notes: notes as String?,
      subject: subject as String?,
      difficulty: difficulty,
      isCompleted: completed,
    );
    if (task.toMap()['dueDate'] != date) {
      throw const FormatException('Invalid task date.');
    }
    return task;
  }
}
