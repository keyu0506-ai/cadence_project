import 'package:cloud_firestore/cloud_firestore.dart';
import 'task.dart';

abstract interface class TaskRepository {
  Stream<List<Task>> watchTasks(String userId);
  Future<void> saveTasks(String userId, List<Task> tasks);
  Future<void> deleteTask(String userId, String taskId);
  Future<void> setWorkDate(String userId, Task task, DateTime? date);
  Future<void> setCompletion(String userId, String taskId, bool completed);
}

class FirestoreTaskRepository implements TaskRepository {
  FirestoreTaskRepository(this._firestore);
  final FirebaseFirestore _firestore;

  @override
  Future<void> setCompletion(String userId, String taskId, bool completed) =>
      _tasks(userId)
          .doc(taskId)
          .update({'isCompleted': completed})
          .timeout(const Duration(seconds: 20));

  @override
  Future<void> deleteTask(String userId, String taskId) =>
      _tasks(userId).doc(taskId).delete().timeout(const Duration(seconds: 20));

  @override
  Future<void> setWorkDate(String userId, Task task, DateTime? date) {
    final document = _tasks(userId).doc(task.id);
    return _firestore.runTransaction<void>((transaction) async {
      final data = (await transaction.get(document)).data();
      if (data == null || data['workDate'] != task.toMap()['workDate']) {
        throw StateError('The task work date changed.');
      }
      transaction.update(document, {
        'workDate': date == null ? FieldValue.delete() : taskDateKey(date),
      });
    });
  }

  CollectionReference<Map<String, dynamic>> _tasks(String userId) {
    if (userId.isEmpty) throw ArgumentError('A signed-in user is required.');
    return _firestore.collection('users').doc(userId).collection('tasks');
  }

  @override
  Stream<List<Task>> watchTasks(String userId) =>
      _tasks(userId).snapshots().map(
        (snapshot) => snapshot.docs
            .map((doc) => Task.fromMap(doc.id, doc.data()))
            .toList(growable: false),
      );

  @override
  Future<void> saveTasks(String userId, List<Task> tasks) async {
    final collection = _tasks(userId);
    if (tasks.isEmpty) return;
    final batch = _firestore.batch();
    // Stable document IDs make retries safe after a lost acknowledgement.
    for (final task in {for (final task in tasks) task.id: task}.values) {
      batch.set(collection.doc(task.id), task.toMap());
    }
    await batch.commit().timeout(const Duration(seconds: 20));
  }
}
