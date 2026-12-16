import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../domain/tasks.dart';

class Accounts implements AccountRepository {
  final _auth = FirebaseAuth.instance;
  @override
  Stream<String?> get sessions =>
      _auth.authStateChanges().map((user) => user?.uid);
  @override
  Future<void> logout() => _run(_auth.signOut);

  @override
  Future<void> resetPassword(String email) => _run(() async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      // Give the same response regardless of whether an address is registered.
      if (e.code != 'user-not-found' && e.code != 'user-disabled') rethrow;
    }
  });

  @override
  Future<void> authenticate(
    String email,
    String password, {
    required bool register,
  }) => _run(() async {
    if (register) {
      await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
    } else {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
    }
  });

  Future<void> _run(Future<void> Function() operation) async {
    try {
      await operation();
    } on FirebaseAuthException catch (e) {
      throw AccountError(switch (e.code) {
        'invalid-credential' ||
        'invalid-login-credentials' ||
        'wrong-password' ||
        'user-not-found' => 'Incorrect email or password.',
        'email-already-in-use' => 'This email is registered. Try logging in.',
        'invalid-email' => 'Enter a valid email address.',
        'weak-password' =>
          'Choose a stronger password with at least 6 characters.',
        'user-disabled' => 'This account has been disabled.',
        'too-many-requests' => 'Too many attempts. Try again later.',
        'network-request-failed' =>
          'Check your internet connection and try again.',
        'operation-not-allowed' =>
          'Email sign-in is unavailable. Contact support.',
        'password-does-not-meet-requirements' =>
          'Choose a stronger password with letters, numbers and symbols.',
        _ => 'We couldn’t complete your request. Please try again.',
      });
    }
  }
}

class FirestoreTasks implements TaskRepository {
  FirestoreTasks(String uid)
    : _tasks = FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('tasks');
  final CollectionReference<Map<String, dynamic>> _tasks;
  @override
  Stream<List<Task>> watch() => _tasks
      .orderBy('due')
      .snapshots()
      .map(
        (snapshot) => snapshot.docs.map((doc) {
          final data = doc.data();
          return Task(
            id: doc.id,
            title: data['title'],
            description: data['description'],
            due: DateTime.parse(data['due']),
            priority: Priority.values.byName(data['priority']),
            done: data['done'],
          );
        }).toList(),
      );
  @override
  Future<void> save(Task task) {
    // Keep calendar dates independent of time zone. Edits preserve concurrent status changes.
    final fields = {
      'title': task.title,
      'description': task.description,
      'due': task.due.toIso8601String().split('T').first,
      'priority': task.priority.name,
    };
    return task.id.isEmpty
        ? _tasks.doc().set({...fields, 'done': task.done})
        : _tasks.doc(task.id).update(fields);
  }

  @override
  Future<void> setDone(String id, bool done) =>
      _tasks.doc(id).update({'done': done});
  @override
  Future<void> delete(String id) => _tasks.doc(id).delete();
}
