import 'package:flutter_test/flutter_test.dart';
import 'package:cadence_project/features/tasks/task.dart';

void main() {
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
