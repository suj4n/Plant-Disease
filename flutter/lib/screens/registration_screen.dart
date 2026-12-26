import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/providers/auth_provider.dart';
import '../core/services/local_accounts.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_text_styles.dart';
import '../core/widgets/bloom.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscure = true;
  bool _obscureConfirm = true;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    final auth = context.read<AuthProvider>();
    final ok = await auth.register(fullName: _name.text, password: _password.text);
    if (!mounted) return;
    setState(() => _busy = false);

    if (ok) {
      showToast(context, 'Account created');
      Navigator.pushNamedAndRemoveUntil(context, '/home', (_) => false);
    } else {
      showToast(context, auth.errorMessage ?? 'Could not create the account');
    }
  }

  Widget _eye(bool obscure, VoidCallback toggle) => IconButton(
        tooltip: obscure ? 'Show password' : 'Hide password',
        onPressed: toggle,
        icon: Icon(obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
      );

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.page, 12, AppSpacing.page, AppSpacing.xl),
          child: Form(
            key: _formKey,
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Align(alignment: Alignment.centerLeft, child: TopBar()),
                  const SizedBox(height: 14),
                  Semantics(
                    header: true,
                    child: Text('Create your account', style: AppTextStyles.hi),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Your account and scans stay on this phone. No email needed.',
                    style: AppTextStyles.k.copyWith(color: c.muted, fontSize: 14),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  TextFormField(
                    controller: _name,
                    textInputAction: TextInputAction.next,
                    textCapitalization: TextCapitalization.words,
                    autofillHints: const [AutofillHints.name],
                    decoration: const InputDecoration(
                      labelText: 'Full name',
                      helperText: 'You will log in with this name',
                    ),
                    validator: (value) {
                      final name = value?.trim() ?? '';
                      if (name.length < LocalAccounts.minNameLength) {
                        return 'Enter your full name';
                      }
                      if (name.length > LocalAccounts.maxNameLength) {
                        return 'Keep it under ${LocalAccounts.maxNameLength} characters';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: _password,
                    obscureText: _obscure,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.newPassword],
                    decoration: InputDecoration(
                      labelText: 'Password',
                      helperText: 'At least ${LocalAccounts.minPasswordLength} characters',
                      suffixIcon: _eye(_obscure, () => setState(() => _obscure = !_obscure)),
                    ),
                    validator: (v) => (v == null || v.length < LocalAccounts.minPasswordLength)
                        ? 'Use at least ${LocalAccounts.minPasswordLength} characters'
                        : null,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: _confirm,
                    obscureText: _obscureConfirm,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _register(),
                    decoration: InputDecoration(
                      labelText: 'Confirm password',
                      suffixIcon: _eye(_obscureConfirm,
                          () => setState(() => _obscureConfirm = !_obscureConfirm)),
                    ),
                    validator: (v) =>
                        v != _password.text ? 'Passwords do not match' : null,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  ElevatedButton(
                    onPressed: _busy ? null : _register,
                    child: _busy
                        ? SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: c.muted),
                          )
                        : const Text('Create account'),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text('Already have an account?',
                          style: AppTextStyles.k.copyWith(color: c.muted, fontSize: 14)),
                      TextButton(
                        // Also reached from inside the app (guest limit), so go
                        // to the login screen rather than just popping.
                        onPressed: () => Navigator.pushNamedAndRemoveUntil(
                            context, '/welcome', (_) => false),
                        child: const Text('Log in'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
