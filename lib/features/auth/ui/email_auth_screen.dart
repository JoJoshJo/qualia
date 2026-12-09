import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/validators.dart';
import '../../../core/widgets/glass_icon_button.dart';
import '../../../core/widgets/gold_button.dart';
import '../../../core/widgets/qualia_background.dart';
import '../data/session.dart';

enum EmailAuthMode { signUp, logIn }

/// Email sign up / log in. Validates locally; submit is fake (mock repo).
class EmailAuthScreen extends ConsumerStatefulWidget {
  const EmailAuthScreen({super.key, required this.mode});

  final EmailAuthMode mode;

  @override
  ConsumerState<EmailAuthScreen> createState() => _EmailAuthScreenState();
}

class _EmailAuthScreenState extends ConsumerState<EmailAuthScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscure = true;
  bool _loading = false;

  bool get _isSignUp => widget.mode == EmailAuthMode.signUp;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() => _loading = true);
    final session = ref.read(sessionProvider.notifier);
    try {
      if (_isSignUp) {
        await session.signUpWithEmail(_email.text, _password.text);
      } else {
        await session.logInWithEmail(_email.text, _password.text);
      }
      // The router redirect moves us on.
    } on Object catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Something went wrong: $e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return QualiaBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: GlassIconButton(
                    icon: Icons.arrow_back_rounded,
                    tooltip: 'Back',
                    onPressed: () => context.canPop() ? context.pop() : context.go(Routes.welcome),
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  _isSignUp ? 'Create your\naccount' : 'Welcome\nback',
                  style: AppText.display(size: 34),
                ),
                const SizedBox(height: 10),
                Text(
                  _isSignUp
                      ? 'Sign up with your email to start exploring.'
                      : 'Log in with your email.',
                  style: AppText.body(size: 13, color: AppColors.mist),
                ),
                const SizedBox(height: 28),
                TextFormField(
                  controller: _email,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.mail_outline_rounded),
                  ),
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  autocorrect: false,
                  textInputAction: TextInputAction.next,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  validator: Validators.email,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _password,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    helperText: _isSignUp ? 'At least ${Validators.passwordMin} characters' : null,
                    helperStyle: AppText.sub(),
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      tooltip: _obscure ? 'Show password' : 'Hide password',
                      icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                  obscureText: _obscure,
                  autofillHints: [_isSignUp ? AutofillHints.newPassword : AutofillHints.password],
                  textInputAction: _isSignUp ? TextInputAction.next : TextInputAction.done,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  validator: Validators.password,
                  onFieldSubmitted: _isSignUp ? null : (_) => _submit(),
                ),
                if (_isSignUp) ...[
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _confirm,
                    decoration: const InputDecoration(
                      labelText: 'Confirm password',
                      prefixIcon: Icon(Icons.lock_outline_rounded),
                    ),
                    obscureText: _obscure,
                    textInputAction: TextInputAction.done,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    validator: (v) => v != _password.text ? 'Passwords don\'t match' : null,
                    onFieldSubmitted: (_) => _submit(),
                  ),
                ],
                if (!_isSignUp)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Password reset is coming soon')),
                      ),
                      child: const Text('Forgot password?'),
                    ),
                  ),
                const SizedBox(height: 28),
                GoldButton(
                  label: _isSignUp ? 'Create account' : 'Log in',
                  expand: true,
                  loading: _loading,
                  onPressed: _submit,
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _isSignUp ? 'Already a member?' : 'New to Qualia?',
                      style: AppText.body(size: 12, color: AppColors.subtle),
                    ),
                    TextButton(
                      onPressed: _loading
                          ? null
                          : () => context.pushReplacement(_isSignUp ? Routes.logIn : Routes.signUp),
                      child: Text(_isSignUp ? 'Log in' : 'Sign up', style: AppText.body(
                        size: 12,
                        weight: FontWeight.w500,
                        color: AppColors.accent,
                      )),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
