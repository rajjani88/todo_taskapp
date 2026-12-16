import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'application/providers.dart';
import 'data/firebase.dart';
import 'firebase_options.dart';
import 'presentation/login.dart';
import 'presentation/home.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Firebase initialization failed: $e');
    runApp(
      const MaterialApp(
        home: Scaffold(
          body: Center(child: Text('Check your Firebase configuration.')),
        ),
      ),
    );
    return;
  }
  runApp(
    ProviderScope(
      overrides: [
        accounts.overrideWith((ref) => Accounts()),
        repository.overrideWith((ref, uid) => FirestoreTasks(uid)),
      ],
      child: const EverydayTasksApp(),
    ),
  );
}

class EverydayTasksApp extends ConsumerWidget {
  const EverydayTasksApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp(
    title: 'Everyday Tasks',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xff6558ea),
        primary: const Color(0xff584cd7),
        surface: Colors.white,
      ),
      scaffoldBackgroundColor: const Color(0xfff6f6fc),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xfff2f3fa),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
    ),
    home: ref
        .watch(session)
        .when(
          loading: () =>
              const Scaffold(body: Center(child: CircularProgressIndicator())),
          error: (_, _) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => ref.invalidate(session),
                child: const Text('Retry connection'),
              ),
            ),
          ),
          data: (uid) =>
              uid == null ? const Login() : Home(key: ValueKey(uid), uid: uid),
        ),
  );
}
