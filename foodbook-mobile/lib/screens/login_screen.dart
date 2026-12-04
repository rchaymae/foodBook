import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../api/api_client.dart';
import '../l10n/strings.dart';
import '../state/providers.dart';
import '../widgets/common.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _login = TextEditingController();
  final _email = TextEditingController();
  final _name = TextEditingController();
  final _password = TextEditingController();
  bool _register = false;
  bool _busy = false;
  String? _error;
  Map<String, String> _fieldErrors = const {};

  @override
  void dispose() {
    for (final c in [_login, _email, _name, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
      _fieldErrors = const {};
    });
    final session = ref.read(sessionProvider.notifier);
    try {
      if (_register) {
        await session.register(_login.text.trim(), _email.text.trim(), _password.text, _name.text.trim());
      } else {
        await session.login(_login.text.trim(), _password.text);
      }
      if (mounted) context.canPop() ? context.pop() : context.go('/');
    } on ApiException catch (e) {
      setState(() {
        _error = S.of(context).errorText(e);
        _fieldErrors = e.fieldErrors;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    String? required(String? v) => v == null || v.trim().isEmpty ? s.requiredField : null;
    return Scaffold(
      appBar: AppBar(title: Text(_register ? s.register : s.login)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Form(
            key: _form,
            child: ListView(padding: const EdgeInsets.all(24), shrinkWrap: true, children: [
              const Icon(Icons.restaurant_menu, size: 56, color: brandColor),
              const SizedBox(height: 8),
              Text('foodBook', textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 24),
              TextFormField(
                key: const Key('login-field'),
                controller: _login,
                autocorrect: false,
                decoration: InputDecoration(
                  labelText: _register ? s.username : s.loginOrEmail,
                  errorText: _fieldErrors['username'],
                ),
                validator: required,
              ),
              if (_register) ...[
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(labelText: s.email, errorText: _fieldErrors['email']),
                  validator: required,
                ),
                TextFormField(controller: _name, decoration: InputDecoration(labelText: s.displayName)),
              ],
              TextFormField(
                key: const Key('password-field'),
                controller: _password,
                obscureText: true,
                decoration: InputDecoration(labelText: s.password, errorText: _fieldErrors['password']),
                validator: required,
                onFieldSubmitted: (_) => _submit(),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ),
              const SizedBox(height: 20),
              FilledButton(
                key: const Key('login-submit'),
                onPressed: _busy ? null : _submit,
                child: Text(_register ? s.register : s.login),
              ),
              TextButton(
                onPressed: () => setState(() => _register = !_register),
                child: Text(_register ? s.haveAccount : s.noAccount),
              ),
              if (!_register) Text(s.demoHint, textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey)),
            ]),
          ),
        ),
      ),
    );
  }
}
