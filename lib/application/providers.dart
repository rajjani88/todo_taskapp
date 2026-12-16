import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/tasks.dart';

final accounts = Provider<AccountRepository>(
  (ref) => throw StateError('Account repository missing from ProviderScope'),
);
final session = StreamProvider((ref) => ref.watch(accounts).sessions);
final repository = Provider.autoDispose.family<TaskRepository, String>(
  (ref, uid) => throw StateError('Task repository missing from ProviderScope'),
);
final tasks = StreamProvider.autoDispose.family<List<Task>, String>(
  (ref, uid) => ref.watch(repository(uid)).watch(),
);
