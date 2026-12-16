import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:task_demo/presentation/editor.dart';
import 'package:task_demo/domain/tasks.dart';

void main() {
  testWidgets(
    'Task sheet keeps save visible with keyboard and preserves edited metadata',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 680);
      addTearDown(tester.view.reset);
      final task = Task(
        id: 'job',
        title: 'Pickup',
        description: 'Bring ID',
        due: DateTime(2027, 1, 7),
        priority: Priority.high,
        done: true,
      );
      Task? result;
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () async {
                    result = await showModalBottomSheet<Task>(
                      context: context,
                      isScrollControlled: true,
                      builder: (_) => Editor(task: task),
                    );
                  },
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
      Future<void> tap(Finder target) async {
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await tap(find.text('Open'));
      await tap(find.byTooltip('Close'));
      expect(result, isNull);
      await tap(find.text('Open'));
      await tester.enterText(find.byType(TextField).first, ' ');
      tester.view.viewInsets = const FakeViewPadding(bottom: 290);
      await tester.pumpAndSettle();
      final save = find.text('Save changes');
      expect(tester.getBottomRight(save).dy, lessThan(390));
      await tap(save);
      expect(find.text('Enter a task title'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'Drop off');
      await tap(save);
      expect(result?.title, 'Drop off');
      expect(result?.description, task.description);
      expect(result?.done, isTrue);
      expect(result?.id, task.id);
      expect(result?.due, task.due);
      expect(result?.priority, task.priority);
    },
  );
}
