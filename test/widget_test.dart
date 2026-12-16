import "dart:async";

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:task_demo/domain/tasks.dart';
import 'package:task_demo/application/providers.dart';
import 'package:task_demo/main.dart';

void main() {
  test('filters combine and earliest due date comes first', () {
    final a = Task(
      title: 'Invoice',
      description: 'Client',
      due: DateTime(2026, 12, 31),
      priority: Priority.high,
    );
    final b = Task(
      title: 'Deliver',
      description: '',
      due: DateTime(2026, 12, 29),
      priority: Priority.low,
      done: true,
    );
    expect(selectTasks([a, b]), [b, a]);
    expect(
      selectTasks(
        [a, b],
        status: Status.incomplete,
        priority: Priority.high,
        search: 'CLIENT',
      ),
      [a],
    );
    expect(
      selectTasks([a, b], status: Status.completed, priority: Priority.high),
      isEmpty,
    );
  });
  testWidgets('invalid login and switching to registration', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [session.overrideWith((_) => Stream.value(null))],
        child: const EverydayTasksApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your email address.'), findsOneWidget);
    await tester.tap(find.text('New to Everyday Tasks? Sign up'));
    await tester.pumpAndSettle();
    expect(find.text('Create your account'), findsOneWidget);
  });
  testWidgets('create, edit, complete, filter and delete on a narrow screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = MemoryTasks();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          session.overrideWith((_) => Stream.value('user')),
          repository.overrideWith((_, _) => store),
        ],
        child: const EverydayTasksApp(),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> tap(Finder f) async {
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    await tester.enterText(find.byType(TextField), 'nonmatching query');
    await tester.pumpAndSettle();
    await tap(find.byTooltip('Choose a date'));
    await tap(find.text('OK'));
    expect(
      tester.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus,
      isFalse,
    );
    expect(tester.testTextInput.isVisible, isFalse);
    await tap(find.text('Completed'));
    await tap(find.text('New task'));
    await tester.enterText(find.byType(TextField).at(1), 'Deliver');
    await tap(find.text('High'));
    await tap(find.text('Add task'));
    expect(find.text('nonmatching query'), findsNothing);
    await tap(find.text('Deliver'));
    await tester.enterText(find.byType(TextField).at(1), 'Deliver order');
    await tap(find.text('Save changes'));
    await tap(find.byTooltip('Mark complete'));
    await tap(find.text('Incomplete'));
    expect(find.text('No matching tasks'), findsOneWidget);
    await tap(find.text('Completed'));
    expect(find.text('Deliver order'), findsOneWidget);
    await tap(find.byTooltip('Filter priority'));
    await tap(find.text('Low'));
    expect(find.text('No matching tasks'), findsOneWidget);
    await tap(find.byTooltip('Filter priority'));
    await tap(find.text('High'));
    await tap(find.byTooltip('Mark incomplete'));
    expect(find.text('No matching tasks'), findsOneWidget);
    await tap(find.text('Incomplete'));
    expect(find.text('Deliver order'), findsOneWidget);
    await tester.drag(find.text('Deliver order'), const Offset(-280, 0));
    await tester.pumpAndSettle();
    await tap(find.text('Cancel'));
    expect(find.text('Deliver order'), findsOneWidget);
    await tap(find.byTooltip('Delete task'));
    await tap(find.text('Delete'));
    expect(find.text('Add your first task'), findsOneWidget);
  });
}

class MemoryTasks implements TaskRepository {
  final changes = StreamController<List<Task>>.broadcast();
  @override
  Stream<List<Task>> watch() async* {
    yield [];
    yield* changes.stream;
  }

  late Task current;
  @override
  Future<void> save(Task task) async {
    current = task;
    changes.add([task]);
  }

  @override
  Future<void> delete(String id) async => changes.add([]);
  @override
  Future<void> setDone(String id, bool done) => save(
    Task(
      title: current.title,
      description: current.description,
      due: current.due,
      priority: current.priority,
      done: done,
    ),
  );
}
