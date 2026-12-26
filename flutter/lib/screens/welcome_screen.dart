import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/providers/auth_provider.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_text_styles.dart';
import '../core/utils/formatting.dart';
import '../core/widgets/bloom.dart';

/// Log in. With fingerprint login turned on it opens on one big fingerprint
/// button; the password form is one tap away. "Continue as guest" is pinned
/// below the scroll area, so it is on screen on any phone at any text size.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _busy = false;
  bool _passwordMode = false;

  @override
  void initState() {
    super.initState();
    _name.text = context.read<AuthProvider>().biometricName ?? '';
  }

  @override
  void dispose() {
    _name.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    final auth = context.read<AuthProvider>();
    final ok = await auth.login(_name.text, _password.text);
    if (!mounted) return;
    setState(() => _busy = false);
    _finish(ok, auth.errorMessage);
  }

  Future<void> _fingerprint() async {
    final auth = context.read<AuthProvider>();
    final ok = await auth.loginWithBiometrics();
    if (!mounted) return;
    _finish(ok, auth.errorMessage);
  }

  void _finish(bool ok, String? error) {
    if (ok) return _enter();
    if (error != null) showToast(context, error); // null: prompt cancelled
  }

  void _enter() => Navigator.pushNamedAndRemoveUntil(context, '/home', (_) => false);

  void _switchAccount() => setState(() {
        _passwordMode = true;
        _name.clear();
        _password.clear();
      });

  @override
  Widget build(BuildContext context) {
    final bioName = context.watch<AuthProvider>().biometricName;
    final fingerprintFirst = bioName != null && !_passwordMode;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(AppSpacing.page, 12, AppSpacing.page, 12),
                child: fingerprintFirst ? _fingerprintView(bioName) : _passwordView(bioName),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.page, 4, AppSpacing.page, 16),
              child: OutlinedButton(
                onPressed: _enter,
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Continue as guest'),
                    SizedBox(width: 6),
                    Icon(Icons.chevron_right_rounded, size: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fingerprintView(String name) {
    final c = context.c;
    final first = firstNameFrom(name);
    return Column(
      children: [
        const Align(alignment: Alignment.centerLeft, child: AppLogo()),
        const SizedBox(height: 28),
        InitialAvatar(name: name, size: 84),
        const SizedBox(height: 12),
        Semantics(
          header: true,
          child: Text('Welcome back, $first', textAlign: TextAlign.center, style: AppTextStyles.headline),
        ),
        const SizedBox(height: 6),
        Text('Touch the sensor to open your plants.',
            textAlign: TextAlign.center, style: AppTextStyles.k.copyWith(color: c.muted, fontSize: 15)),
        const SizedBox(height: 30),
        Semantics(
          button: true,
          label: 'Log in with fingerprint',
          excludeSemantics: true,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Theme.of(context).brightness == Brightness.dark
                  ? const Color(0xFF172A1F)
                  : const Color(0xFFEEF8F1),
            ),
            child: Material(
              color: c.mint,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: _fingerprint,
                child: SizedBox.square(
                  dimension: 150,
                  child: Icon(Icons.fingerprint_rounded, size: 72, color: c.link),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        TextButton(
          onPressed: () => setState(() => _passwordMode = true),
          child: const Text('Use password instead'),
        ),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('Not $first?', style: AppTextStyles.k.copyWith(color: c.muted, fontSize: 14)),
            TextButton(onPressed: _switchAccount, child: const Text('Switch account')),
          ],
        ),
      ],
    );
  }

  Widget _passwordView(String? bioName) {
    final c = context.c;
    return Form(
      key: _formKey,
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Align(alignment: Alignment.centerLeft, child: AppLogo()),
            const SizedBox(height: 18),
            Semantics(header: true, child: Text('Log in', style: AppTextStyles.headline)),
            const SizedBox(height: 4),
            Text('Welcome back. Your account is stored on this phone.',
                style: AppTextStyles.k.copyWith(color: c.muted, fontSize: 15)),
            const SizedBox(height: 18),
            TextFormField(
              controller: _name,
              textInputAction: TextInputAction.next,
              textCapitalization: TextCapitalization.words,
              autofillHints: const [AutofillHints.username],
              decoration: const InputDecoration(labelText: 'Name'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter your name' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _password,
              obscureText: _obscure,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              onFieldSubmitted: (_) => _login(),
              decoration: InputDecoration(
                labelText: 'Password',
                suffixIcon: IconButton(
                  tooltip: _obscure ? 'Show password' : 'Hide password',
                  icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              validator: (v) {
                if (v == null || v.isEmpty) return 'Enter your password';
                if (v.length < 6) return 'Use at least 6 characters';
                return null;
              },
            ),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: _busy ? null : _login,
              child: _busy
                  ? SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: c.muted),
                    )
                  : const Text('Log in'),
            ),
            const SizedBox(height: 12),
            if (bioName != null) ...[
              Row(
                children: [
                  Expanded(child: Divider(color: c.line)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text('or', style: AppTextStyles.k.copyWith(color: c.muted)),
                  ),
                  Expanded(child: Divider(color: c.line)),
                ],
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _busy ? null : () => setState(() => _passwordMode = false),
                icon: Icon(Icons.fingerprint_rounded, color: c.link),
                label: const Text('Log in with fingerprint'),
              ),
            ] else
              Text('After logging in, you can turn on fingerprint login in Profile.',
                  textAlign: TextAlign.center, style: AppTextStyles.small.copyWith(color: c.muted)),
            const SizedBox(height: 4),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('New here?', style: AppTextStyles.k.copyWith(color: c.muted, fontSize: 14)),
                TextButton(
                  onPressed: () => Navigator.pushNamed(context, '/register'),
                  child: const Text('Create an account'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
