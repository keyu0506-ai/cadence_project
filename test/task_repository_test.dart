import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cadence_project/features/tasks/task.dart';
import 'package:cadence_project/features/tasks/task_repository.dart';
import 'package:cadence_project/features/tasks/task_details_writer.dart';
import 'package:cadence_project/features/schedule/today_plan.dart';

// Exercise the real repository's paths, serialization and batch behavior with
// a narrow Firestore adapter double. This does not emulate server security rules.
class RecordingFirestore extends Fake implements FirebaseFirestore {
  final writes = <String, Object?>{};
  final acknowledgement = Completer<void>();
  int commits = 0;
  @override
  CollectionReference<Map<String, dynamic>> collection(String path) =>
      RecordingCollection(path);
  @override
  WriteBatch batch() => RecordingBatch(this);
}

// Test-only double for SDK references; production code uses the SDK instances.
// ignore: subtype_of_sealed_class
class RecordingCollection extends Fake
    implements CollectionReference<Map<String, dynamic>> {
  RecordingCollection(this.location);
  final String location;
  @override
  DocumentReference<Map<String, dynamic>> doc([String? path]) =>
      RecordingDocument('$location/$path');
}

// ignore: subtype_of_sealed_class
class RecordingDocument extends Fake
    implements DocumentReference<Map<String, dynamic>> {
  RecordingDocument(this.path);
  @override
  final String path;
  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) =>
      RecordingCollection('$path/$collectionPath');
}

class RecordingBatch extends Fake implements WriteBatch {
  RecordingBatch(this.firestore);
  final RecordingFirestore firestore;
  @override
  void set<T>(DocumentReference<T> document, T data, [SetOptions? options]) {
    firestore.writes[document.path] = data;
  }

  @override
  Future<void> commit() {
    firestore.commits++;
    return firestore.acknowledgement.future;
  }
}

class _EditingFirestore extends RecordingFirestore {
  final documents = <String, Map<String, dynamic>>{};

  @override
  Future<T> runTransaction<T>(
    TransactionHandler<T> transactionHandler, {
    Duration timeout = const Duration(seconds: 30),
    int maxAttempts = 5,
  }) async {
    final transaction = _EditingTransaction(documents);
    final result = await transactionHandler(transaction);
    writes.addAll(transaction.pending);
    return result;
  }
}

class _EditingTransaction extends Fake implements Transaction {
  _EditingTransaction(this.documents);

  final Map<String, Map<String, dynamic>> documents;
  final pending = <String, Object?>{};

  @override
  Future<DocumentSnapshot<T>> get<T extends Object?>(
    DocumentReference<T> documentReference,
  ) async {
    expect(
      pending,
      isEmpty,
      reason: 'Firestore requires all reads before writes',
    );
    return _EditingSnapshot(documents[documentReference.path] as T?);
  }

  @override
  Transaction set<T>(
    DocumentReference<T> documentReference,
    T data, [
    SetOptions? options,
  ]) {
    pending[documentReference.path] = data;
    return this;
  }

  @override
  Transaction update(
    DocumentReference documentReference,
    Map<Object, Object?> data,
  ) {
    pending[documentReference.path] = data;
    return this;
  }
}

class _EditingSnapshot<T> extends Fake implements DocumentSnapshot<T> {
  _EditingSnapshot(this.value);

  final T? value;

  @override
  T? data() => value;
}

void main() {
  test(
    'Task edits move the work session atomically and preserve completion',
    () async {
      const taskPath = 'users/alice/tasks/read';
      const oldPlan = 'users/alice/todayPlans/2026-12-16';
      const newPlan = 'users/alice/todayPlans/2026-12-17';
      final firstDate = DateTime(2026, 12, 16);
      final secondDate = DateTime(2026, 12, 17);
      final original = Task(id: 'read', title: 'Read', dueDate: secondDate);
      final edited = Task(
        id: 'read',
        title: 'Read chapter two',
        dueDate: secondDate,
        workDate: secondDate,
        estimatedMinutes: 45,
      );
      const block = TodayBlock('read', 600, 30);
      final firestore = _EditingFirestore();
      firestore.documents[taskPath] = {
        ...original.toMap(),
        'isCompleted': true,
      };
      firestore.documents[oldPlan] = TodayPlan(blocks: [block]).toMap();
      firestore.documents[newPlan] = TodayPlan(
        blocks: [const TodayBlock('other', 660, 30)],
      ).toMap();
      final writer = FirestoreTaskDetailsWriter(firestore);

      Future<void> move(int start) => writer.save(
        'alice',
        original,
        edited,
        previous: (date: firstDate, block: block),
        workDate: secondDate,
        start: start,
        duration: 45,
      );

      await expectLater(move(660), throwsStateError);
      expect(firestore.writes, isEmpty);
      await move(750);
      expect((firestore.writes[oldPlan] as Map)['blocks'], isEmpty);
      final destination = TodayPlan.fromMap(
        Map<String, dynamic>.from(firestore.writes[newPlan] as Map),
      );
      expect(taskBlock(destination, 'read')?.start, 750);
      expect(taskBlock(destination, 'read')?.duration, 45);
      expect(firestore.writes[taskPath], {
        'title': 'Read chapter two',
        'workDate': '2026-12-17',
        'estimatedMinutes': 45,
      });
    },
  );
  test(
    'Repository batches owner-scoped writes and awaits server acknowledgement',
    () async {
      final firestore = RecordingFirestore();
      final repository = FirestoreTaskRepository(firestore);
      final tasks = [
        Task(
          id: 'a',
          title: 'Read',
          dueDate: DateTime(2026, 9, 23),
          notes: 'Chapter 2',
        ),
        Task(id: 'b', title: 'Write', dueDate: DateTime(2026, 9, 25)),
      ];
      var finished = false;
      final save = repository
          .saveTasks('alice', tasks)
          .then((_) => finished = true);
      await Future<void>.delayed(Duration.zero);
      expect(finished, isFalse);
      expect(firestore.commits, 1);
      expect(firestore.writes.keys, [
        'users/alice/tasks/a',
        'users/alice/tasks/b',
      ]);
      expect(firestore.writes['users/alice/tasks/a'], tasks.first.toMap());
      firestore.acknowledgement.complete();
      await save;
      await repository.saveTasks('alice', tasks);
      expect(firestore.writes, hasLength(2));
      expect(firestore.commits, 2);
    },
  );

  test(
    'Repository propagates permission failures for the review screen to retry',
    () async {
      final firestore = RecordingFirestore();
      final repository = FirestoreTaskRepository(firestore);
      final save = repository.saveTasks('alice', [
        Task(id: 'a', title: 'Read', dueDate: DateTime(2026)),
      ]);
      final result = expectLater(save, throwsA(isA<FirebaseException>()));
      firestore.acknowledgement.completeError(
        FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'),
      );
      await result;
    },
  );
}
