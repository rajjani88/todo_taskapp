import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/providers.dart';
import '../domain/tasks.dart';
import '../domain/email.dart';

enum _Mode { login, register, reset, sent }

class Login extends ConsumerStatefulWidget {
  const Login({super.key});
  @override
  ConsumerState<Login> createState() => _LoginState();
}

class _LoginState extends ConsumerState<Login> {
  final email = TextEditingController(), password = TextEditingController();
  _Mode mode = _Mode.login;
  bool busy = false, hidden = true;
  String? error;
  bool get register => mode == _Mode.register;
  bool get reset => mode == _Mode.reset;
  bool get sent => mode == _Mode.sent;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  void changeMode(_Mode next) {
    FocusScope.of(context).unfocus();
    password.clear();
    setState(() {
      mode = next;
      error = null;
      hidden = true;
    });
  }

  String? validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'Enter your password.';
    if (register && value.length < 6) return 'Use at least 6 characters.';
    return null;
  }

  Future<void> submit(BuildContext formContext) async {
    if (busy || sent) return;
    setState(() => error = null);
    if (!Form.of(formContext).validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => busy = true);
    try {
      final account = ref.read(accounts);
      final address = email.text.trim();
      if (reset) {
        await account.resetPassword(address);
        if (mounted) changeMode(_Mode.sent);
      } else {
        await account.authenticate(address, password.text, register: register);
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is AccountError ? e.message : 'Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String get heading => switch (mode) {
    _Mode.login => 'Welcome back',
    _Mode.register => 'Create your account',
    _Mode.reset => 'Forgot password?',
    _Mode.sent => 'Check your email',
  };

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Form(
              key: ValueKey(mode),
              onChanged: () {
                if (error != null) setState(() => error = null);
              },
              child: Builder(
                builder: (context) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 84,
                        height: 84,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(25),
                          gradient: const LinearGradient(
                            colors: [Color(0xff8983ff), Color(0xff574bd5)],
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x406357ed),
                              blurRadius: 25,
                              offset: Offset(0, 12),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.check_rounded,
                          color: Colors.white,
                          size: 60,
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    Text(
                      heading,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 26,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      sent
                          ? 'If an account exists for ${email.text.trim()}, you’ll receive a password reset link. Check your spam folder too.'
                          : reset
                          ? 'Enter your email to request a password reset link.'
                          : 'Keep your gigs and deadlines in one place.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.black54),
                    ),
                    const SizedBox(height: 32),
                    if (!sent) ...[
                      TextFormField(
                        controller: email,
                        enabled: !busy,
                        validator: validateEmail,
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        keyboardType: TextInputType.emailAddress,
                        autocorrect: false,
                        autofillHints: const [AutofillHints.email],
                        textInputAction: reset
                            ? TextInputAction.done
                            : TextInputAction.next,
                        onFieldSubmitted: reset ? (_) => submit(context) : null,
                        decoration: const InputDecoration(
                          labelText: 'Email address',
                          prefixIcon: Icon(Icons.mail_outline),
                        ),
                      ),
                      if (!reset) ...[
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: password,
                          enabled: !busy,
                          validator: validatePassword,
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          obscureText: hidden,
                          autocorrect: false,
                          enableSuggestions: false,
                          autofillHints: [
                            register
                                ? AutofillHints.newPassword
                                : AutofillHints.password,
                          ],
                          onFieldSubmitted: (_) => submit(context),
                          decoration: InputDecoration(
                            labelText: 'Password',
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              tooltip: hidden
                                  ? 'Show password'
                                  : 'Hide password',
                              onPressed: () => setState(() => hidden = !hidden),
                              icon: Icon(
                                hidden
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                            ),
                          ),
                        ),
                        if (!register)
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: busy
                                  ? null
                                  : () => changeMode(_Mode.reset),
                              child: const Text('Forgot password?'),
                            ),
                          ),
                      ],
                      if (error != null)
                        Semantics(
                          liveRegion: true,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Text(
                              error!,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: busy ? null : () => submit(context),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 52),
                        ),
                        child: Text(
                          busy
                              ? 'Please wait…'
                              : reset
                              ? 'Send reset link'
                              : register
                              ? 'Sign up'
                              : 'Log in',
                        ),
                      ),
                    ],
                    TextButton(
                      onPressed: busy
                          ? null
                          : () => changeMode(
                              mode == _Mode.login
                                  ? _Mode.register
                                  : _Mode.login,
                            ),
                      child: Text(
                        register
                            ? 'Already registered? Log in'
                            : reset || sent
                            ? 'Back to login'
                            : 'New to Everyday Tasks? Sign up',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
