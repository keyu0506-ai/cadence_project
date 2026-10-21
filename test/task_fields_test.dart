import 'package:flutter_test/flutter_test.dart';
import 'package:cadence_project/features/tasks/task.dart';

void main() {
  test('Durations support legacy tasks, validation and round trips', () {
    final legacy = Task.fromMap('old', {
      'title': 'Read',
      'dueDate': '2026-10-20',
    });
    expect(legacy.estimatedMinutes, isNull);
    final task = TaskDraft(
      id: '1',
      title: 'Read',
      dueDate: DateTime(2026, 10, 20),
      estimatedMinutes: 90,
    ).confirm();
    expect(Task.fromMap(task.id, task.toMap()).estimatedMinutes, 90);
    expect(formatDuration(90), '1 hr 30 min');
    for (final invalid in [0, -1, 1.5, '30', 10081]) {
      expect(() => parseEstimatedMinutes(invalid), throwsFormatException);
    }
    expect(validateDuration(''), isNull);
    expect(validateDuration('30'), isNull);
    expect(validateDuration('2 hrs'), isNotNull);
  });
  test('Old tasks load with defaults and new fields round trip', () {
    final legacy = Task.fromMap('old', {
      'title': 'Read',
      'dueDate': '2026-10-20',
    });
    expect(legacy.difficulty, TaskDifficulty.medium);
    expect(legacy.isCompleted, false);
    final task = Task(
      id: 'new',
      title: 'Essay',
      dueDate: DateTime(2026, 10, 20),
      difficulty: TaskDifficulty.difficult,
      isCompleted: true,
    );
    final restored = Task.fromMap(task.id, task.toMap());
    expect(restored.difficulty, TaskDifficulty.difficult);
    expect(restored.isCompleted, true);
    expect(
      () => Task.fromMap('bad', {...task.toMap(), 'difficulty': 'urgent'}),
      throwsFormatException,
    );
    expect(
      () => Task.fromMap('bad', {...task.toMap(), 'isCompleted': 'yes'}),
      throwsFormatException,
    );
  });
  test('Confirmation retains difficulty and starts incomplete', () {
    final task = TaskDraft(
      id: 'draft',
      title: 'Essay',
      dueDate: DateTime(2026, 10, 20),
      difficulty: TaskDifficulty.difficult,
      isCompleted: true,
    ).confirm();
    expect(task.difficulty, TaskDifficulty.difficult);
    expect(task.isCompleted, false);
  });
}
