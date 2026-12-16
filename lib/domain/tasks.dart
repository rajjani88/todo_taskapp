enum Priority { low, medium, high }

enum Status { all, incomplete, completed }

class Task {
  const Task({
    this.id = '',
    required this.title,
    required this.description,
    required this.due,
    required this.priority,
    this.done = false,
  });
  final String id, title, description;
  final DateTime due;
  final Priority priority;
  final bool done;
}

List<Task> selectTasks(
  Iterable<Task> tasks, {
  Priority? priority,
  Status status = Status.all,
  String search = '',
  DateTime? day,
}) {
  final query = search.trim().toLowerCase();
  return tasks
      .where(
        (t) =>
            (day == null || day == t.due) &&
            (priority == null || priority == t.priority) &&
            (status == Status.all || t.done == (status == Status.completed)) &&
            '${t.title} ${t.description}'.toLowerCase().contains(query),
      )
      .toList()
    ..sort((a, b) {
      final order = a.due.compareTo(b.due);
      return order == 0 ? a.title.compareTo(b.title) : order;
    });
}

abstract interface class TaskRepository {
  Stream<List<Task>> watch();
  Future<void> save(Task task);
  Future<void> setDone(String id, bool done);
  Future<void> delete(String id);
}

abstract interface class AccountRepository {
  Stream<String?> get sessions;
  Future<void> authenticate(
    String email,
    String password, {
    required bool register,
  });
  Future<void> resetPassword(String email);
  Future<void> logout();
}

class AccountError implements Exception {
  const AccountError(this.message);
  final String message;
}
