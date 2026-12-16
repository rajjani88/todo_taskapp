import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:task_demo/application/providers.dart';
import 'package:task_demo/domain/tasks.dart';
import 'package:task_demo/presentation/editor.dart';
import 'package:task_demo/presentation/home.dart';
import 'package:task_demo/presentation/task_calendar.dart';

void main() {
  test('dates stay unambiguous across New Year', () {
    const locale = DefaultMaterialLocalizations();
    final lastDay = DateTime(2026, 12, 31);
    final firstDay = DateTime(2027);
    expect(taskGroup(locale, firstDay, lastDay), 'Tomorrow');
    expect(taskGroup(locale, firstDay, firstDay), 'Today');
    expect(taskGroup(locale, lastDay, firstDay), 'Past due dates');
    expect(taskDate(locale, lastDay, firstDay), contains('2026'));
    expect(taskGroup(locale, DateTime(2027, 2), lastDay), contains('2027'));
  });

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    testWidgets(
      'Long tasks remain readable and editable on a narrow $platform screen',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 640);
        addTearDown(tester.view.reset);
        final job = Task(
          id: '1',
          title: 'A' * 120,
          description: 'Note ' * 400,
          due: DateTime(2031, 4, 5),
          priority: Priority.medium,
        );
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              tasks.overrideWith((_, _) => Stream.value([job])),
              todayProvider.overrideWithValue(DateTime(2030)),
            ],
            child: MaterialApp(
              theme: ThemeData(platform: platform),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: const TextScaler.linear(1.5)),
                child: child!,
              ),
              home: const Home(uid: 'tester'),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text(job.title));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.text(job.title));
        await tester.pumpAndSettle();
        final fields = tester
            .widgetList<TextField>(
              find.descendant(
                of: find.byType(Editor),
                matching: find.byType(TextField),
              ),
            )
            .toList();
        expect(fields[0].controller!.text, job.title);
        expect(fields[1].controller!.text, job.description);
        expect(find.text('Save changes').hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
