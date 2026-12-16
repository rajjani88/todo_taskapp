import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:task_demo/main.dart' as app;
import 'package:task_demo/presentation/editor.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Live Firebase accounts and task lifecycle', (tester) async {
    await app.main();
    final auth = FirebaseAuth.instance;
    final db = FirebaseFirestore.instance;
    final random = Random.secure();
    final run = DateTime.now().microsecondsSinceEpoch;
    final password =
        'T!7a${List.generate(16, (_) => random.nextInt(10)).join()}';
    final owner = 'tasks-$run@example.com';
    final other = 'tasks-$run-b@example.com';
    const server = GetOptions(source: Source.server);
    final created = <String, String>{};

    Future<void> wait(Finder target) async {
      final end = DateTime.now().add(const Duration(seconds: 25));
      while (target.evaluate().isEmpty && DateTime.now().isBefore(end)) {
        await tester.pump(const Duration(milliseconds: 150));
      }
      if (target.evaluate().isEmpty) {
        final labels = tester
            .widgetList<Text>(find.byType(Text))
            .map((w) => w.data);
        fail('Missing $target. Labels: $labels');
      }
      await tester.pumpAndSettle();
    }

    Future<void> tap(Finder target) async {
      await wait(target);
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    Future<void> press(String label) => tap(find.text(label));
    Future<void> icon(String label) => tap(find.byTooltip(label));
    final fields = find.byType(TextFormField);
    Future<void> credentials(String email, String secret) async {
      await tester.enterText(fields.first, email);
      await tester.enterText(fields.last, secret);
      await tester.pumpAndSettle();
    }

    Future<void> register(String email) async {
      await press('New to Everyday Tasks? Sign up');
      await credentials(email, password);
      await press('Sign up');
      await wait(find.text('My tasks'));
      final user = auth.currentUser!;
      expect(user.email, email);
      created[email] = user.uid;
      await wait(find.text('Add your first task'));
    }

    Future<void> cleanup() async {
      for (final entry in created.entries.toList().reversed) {
        if (auth.currentUser?.uid != entry.value) {
          await auth.signInWithEmailAndPassword(
            email: entry.key,
            password: password,
          );
        }
        expect(auth.currentUser!.uid, entry.value);
        final docs = await db
            .collection('users/${entry.value}/tasks')
            .get(server);
        for (final doc in docs.docs) {
          await doc.reference.delete();
        }
        await auth.currentUser!.delete();
        debugPrint('Removed test account and tasks');
      }
    }

    try {
      await wait(find.text('Welcome back'));
      await credentials('broken@domain', '');
      await press('Log in');
      expect(find.text('Enter a valid email address.'), findsOneWidget);
      await register(owner);
      final tasks = db.collection('users/${created[owner]}/tasks');
      debugPrint('Registration and initial Firestore read passed');

      await press('Completed');
      await press('New task');
      await press('Add task');
      expect(find.text('Enter a task title'), findsOneWidget);
      final inputs = find.byType(TextField);
      final editorFields = find.descendant(
        of: find.byType(Editor),
        matching: inputs,
      );
      await tester.enterText(editorFields.first, 'Delivery');
      await tester.enterText(editorFields.last, 'Bring invoice');
      await press('High');
      await press('Due date');
      final tomorrow = DateUtils.addDaysToDate(DateTime.now(), 1);
      if (tomorrow.day == 1) await icon('Next month');
      await press(tomorrow.day.toString());
      await press('OK');
      await press('Add task');
      await wait(find.text('Tomorrow'));
      await press('New task');
      await tester.enterText(editorFields.first, 'Pickup');
      await press('Low');
      await press('Add task');
      await wait(find.text('Today'));
      await db.waitForPendingWrites();
      final saved = await tasks.orderBy('due').get(server);
      expect(saved.docs.map((d) => d['title']), ['Pickup', 'Delivery']);
      expect(saved.docs.last['description'], 'Bring invoice');
      expect(saved.docs.last['priority'], 'high');
      expect(
        tester.getTopLeft(find.text('Pickup')).dy,
        lessThan(tester.getTopLeft(find.text('Delivery')).dy),
      );
      debugPrint('Create, date picker and server ordering passed');

      await press('Pickup');
      await tester.enterText(editorFields.first, 'Collect package');
      await press('Medium');
      await press('Save changes');
      await wait(find.text('Collect package'));
      await tap(find.byTooltip('Mark complete').first);
      await db.waitForPendingWrites();
      final edited = await saved.docs.first.reference.get(server);
      expect(edited['title'], 'Collect package');
      expect(edited['priority'], 'medium');
      expect(edited['done'], true);
      await press('Completed');
      expect(find.text('Delivery'), findsNothing);
      await icon('Filter priority');
      await press('High');
      await wait(find.text('No matching tasks'));
      await press('Incomplete');
      await wait(find.text('Delivery'));
      await icon('Show all tasks');
      await db.disableNetwork();
      try {
        await icon('Mark incomplete');
        final offline = await saved.docs.first.reference.get(
          const GetOptions(source: Source.cache),
        );
        expect(offline['done'], false);
        expect(offline.metadata.hasPendingWrites, isTrue);
      } finally {
        await db.enableNetwork();
      }
      await db.waitForPendingWrites();
      expect((await saved.docs.first.reference.get(server))['done'], false);
      await tester.enterText(inputs.first, 'invoice');
      await tester.pumpAndSettle();
      expect(find.text('Collect package'), findsNothing);
      expect(find.text('Delivery'), findsOneWidget);
      await tester.enterText(inputs.first, '');
      await tester.pumpAndSettle();
      await icon('Choose a date');
      await press('OK');
      expect(
        tester.widget<TextField>(inputs.first).focusNode!.hasFocus,
        isFalse,
      );
      expect(find.text('Delivery'), findsNothing);
      await icon('Show all tasks');
      debugPrint(
        'Edit, completion, search, calendar and combined filters passed',
      );

      await icon('Log out');
      await press('Log out');
      await press('New to Everyday Tasks? Sign up');
      await credentials(owner, password);
      await press('Sign up');
      await wait(find.text('This email is registered. Try logging in.'));
      await press('Already registered? Log in');
      await register(other);
      await expectLater(
        tasks.get(server),
        throwsA(
          isA<FirebaseException>().having(
            (e) => e.code,
            'code',
            'permission-denied',
          ),
        ),
      );
      debugPrint('Cross-account access denied');
      await icon('Log out');
      await press('Log out');
      await wait(find.text('Welcome back'));
      await credentials(owner, 'incorrect-password');
      await press('Log in');
      await wait(find.text('Incorrect email or password.'));
      await press('Forgot password?');
      await press('Send reset link');
      await wait(find.text('Check your email'));
      await press('Back to login');
      await credentials(owner, password);
      await press('Log in');
      await wait(find.text('Collect package'));
      debugPrint('Logout, incorrect password, reset request and login passed');

      await tester.drag(find.text('Delivery'), const Offset(-310, 0));
      await tester.pumpAndSettle();
      await press('Cancel');
      await tap(find.byTooltip('Delete task').first);
      await press('Delete');
      await wait(find.text('Delivery'));
      await icon('Delete task');
      await press('Delete');
      await wait(find.text('Add your first task'));
      await db.waitForPendingWrites();
      expect((await tasks.get(server)).docs, isEmpty);
      debugPrint('Delete and server verification passed');
    } finally {
      final current = auth.currentUser;
      if (current != null && [owner, other].contains(current.email)) {
        created[current.email!] = current.uid;
      }
      await cleanup();
    }
  }, skip: !const bool.fromEnvironment('LIVE_FIREBASE'));
}
