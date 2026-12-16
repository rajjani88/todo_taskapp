import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:task_demo/application/providers.dart';
import 'package:task_demo/domain/email.dart';
import 'package:task_demo/domain/tasks.dart';
import 'package:task_demo/main.dart';

class TestAccounts implements AccountRepository {
  final changes = StreamController<String?>.broadcast();
  String? resetEmail;
  bool registered = false;

  @override
  Stream<String?> get sessions async* {
    yield null;
    yield* changes.stream;
  }

  @override
  Future<void> authenticate(
    String email,
    String password, {
    required bool register,
  }) async {
    if (password != 'secret123') {
      throw const AccountError('Incorrect email or password.');
    }
    registered = register;
    changes.add('worker');
  }

  @override
  Future<void> logout() async => changes.add(null);

  @override
  Future<void> resetPassword(String email) async {
    resetEmail = email;
  }
}

void main() {
  test('email validation handles common formats and malformed addresses', () {
    expect(validateEmail('  Worker+job@a.example.co.in '), isNull);
    for (final bad in [
      '',
      'a@',
      '.a@b.com',
      'a..b@c.com',
      'a@-domain.net',
      'x@domain..org',
      'a@b.c',
      'a@host',
      'a@b@c.com',
      'a b@c.net',
      'a@b_1.com',
      'a@x.123',
      '${'a' * 65}@b.net',
    ]) {
      expect(validateEmail(bad), isNotNull, reason: bad);
    }
  });

  testWidgets(
    'registration, logout, invalid credentials, recovery and sign in',
    (tester) async {
      final service = TestAccounts();
      addTearDown(service.changes.close);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            accounts.overrideWithValue(service),
            tasks.overrideWith((_, _) => Stream.value(<Task>[])),
          ],
          child: const EverydayTasksApp(),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> tap(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      Future<void> press(String label) => tap(find.text(label));
      final fields = find.byType(TextFormField);
      await press('New to Everyday Tasks? Sign up');
      await tester.enterText(fields.first, 'worker@example.com');
      await tester.enterText(fields.last, 'short');
      await press('Sign up');
      expect(find.text('Use at least 6 characters.'), findsOneWidget);
      await tester.enterText(fields.last, 'secret123');
      await press('Sign up');
      expect(service.registered, isTrue);
      expect(find.text('My tasks'), findsOneWidget);
      await tap(find.byTooltip('Log out'));
      expect(find.text('Log out?'), findsOneWidget);
      await press('Cancel');
      expect(find.text('My tasks'), findsOneWidget);
      await tap(find.byTooltip('Log out'));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('My tasks'), findsOneWidget);
      await tap(find.byTooltip('Log out'));
      await press('Log out');
      expect(find.text('Welcome back'), findsOneWidget);
      await tester.enterText(fields.first, ' worker@example.com ');
      await tester.enterText(fields.last, 'wrong');
      await press('Log in');
      expect(find.text('Incorrect email or password.'), findsOneWidget);
      await press('Forgot password?');
      expect(fields, findsOneWidget);
      await press('Send reset link');
      expect(service.resetEmail, 'worker@example.com');
      expect(find.text('Check your email'), findsOneWidget);
      await press('Back to login');
      await tester.enterText(fields.last, 'secret123');
      await press('Log in');
      expect(service.registered, isFalse);
      expect(find.text('My tasks'), findsOneWidget);
    },
  );
}
