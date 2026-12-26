import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/providers/app_settings.dart';
import '../core/providers/auth_provider.dart';
import '../core/services/api_service.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import '../core/widgets/app_shell.dart';
import '../core/widgets/bloom.dart';

const String kAppVersion = '3.2.0';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _signOut(BuildContext context) async {
    final ok = await confirmDialog(
      context,
      title: 'Sign out?',
      message: 'Your scans and plants stay on this phone. You can log back in any time.',
      confirm: 'Sign out',
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    await context.read<AuthProvider>().logout();
    if (!context.mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/welcome', (_) => false);
  }

  Future<void> _toggleFingerprint(BuildContext context, bool on) async {
    final auth = context.read<AuthProvider>();
    final message = await auth.setBiometricEnabled(on);
    if (!context.mounted) return;
    if (message != null) return showToast(context, message);
    if (auth.biometricEnabled == on) {
      showToast(context, on ? 'Fingerprint login is on' : 'Fingerprint login turned off');
    }
  }

  void _info(BuildContext context, String title, String body) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: Text(body)),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final auth = context.watch<AuthProvider>();
    final settings = context.watch<AppSettings>();
    final signedIn = auth.isAuthenticated;

    return AppShell(
      body: AppScrollBody(
        children: [
          const PageTitle(title: 'Profile'),
          Tile(
            child: Row(
              children: [
                InitialAvatar(name: auth.displayName, size: 60),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(auth.displayName ?? 'Guest',
                          style: AppTextStyles.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                      Text(signedIn ? 'Account stored on this phone' : 'Guest mode · can track 1 plant',
                          style: AppTextStyles.k.copyWith(color: c.muted)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (signedIn)
            Tile(
              color: c.mint,
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: SwitchListTile(
                value: auth.biometricEnabled,
                onChanged: (v) => _toggleFingerprint(context, v),
                title: Text('Fingerprint login', style: AppTextStyles.label),
                subtitle: Text('Log in with one touch instead of your password',
                    style: AppTextStyles.k.copyWith(color: c.muted)),
              ),
            )
          else
            Tile(
              color: c.peach,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Keep more than one plant', style: AppTextStyles.title),
                  const SizedBox(height: 4),
                  Text(
                    'A free account lets you track as many plants as you like and use '
                    'fingerprint login. It stays on this phone.',
                    style: AppTextStyles.k.copyWith(color: c.muted, fontSize: 14),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => Navigator.pushNamed(context, '/register'),
                    child: const Text('Create an account'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: () => Navigator.pushNamedAndRemoveUntil(context, '/welcome', (_) => false),
                    child: const Text('Log in'),
                  ),
                ],
              ),
            ),
          Tile(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Appearance', style: AppTextStyles.title),
                const SizedBox(height: 8),
                Seg<ThemeMode>(
                  options: const {
                    ThemeMode.light: 'Light',
                    ThemeMode.dark: 'Dark',
                    ThemeMode.system: 'System',
                  },
                  selected: settings.themeMode,
                  onChanged: settings.setThemeMode,
                ),
              ],
            ),
          ),
          Tile(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Column(
              children: [
                _Row(
                  icon: Icons.eco_outlined,
                  label: 'About PlantDoc',
                  onTap: () => _info(
                    context,
                    'About PlantDoc',
                    'PlantDoc detects plant diseases from a leaf photo using a MobileNetV2 '
                        'model trained on 20 plant and disease classes across apple, potato, '
                        'strawberry and tomato. It runs on your phone, so scans work offline.\n\n'
                        'Results are AI suggestions, not confirmed diagnoses. Confirm with a '
                        'local agricultural extension officer before treating a valuable crop.',
                  ),
                ),
                _Row(
                  icon: Icons.lock_outline_rounded,
                  label: 'Privacy',
                  onTap: () => _info(
                    context,
                    'Privacy',
                    'Your account, scans and plants are stored only on this phone. Passwords '
                        'are kept as a one-way hash, never as text.\n\n'
                        'Leaf photos are analysed on the phone. Only if that fails is a photo '
                        'sent to the PlantDoc server, and it is not kept there.',
                  ),
                ),
                _Row(
                  icon: Icons.description_outlined,
                  label: 'Terms of use',
                  onTap: () => _info(
                    context,
                    'Terms of use',
                    'PlantDoc is for guidance only. Results can be wrong, especially on '
                        'unclear photos or plants outside the 20 supported classes. Always '
                        'confirm a diagnosis before treating.',
                  ),
                ),
                const _Row(icon: Icons.info_outline_rounded, label: 'Version', value: kAppVersion),
                _Row(
                  icon: Icons.cloud_outlined,
                  label: 'Server',
                  value: ApiService.isConfiguredForProduction ? 'Cloud' : 'Development',
                ),
              ],
            ),
          ),
          if (signedIn)
            OutlinedButton.icon(
              onPressed: () => _signOut(context),
              style: redOutline(context),
              icon: const Icon(Icons.logout_rounded, size: 20),
              label: const Text('Sign out'),
            )
          else
            OutlinedButton(
              onPressed: () => Navigator.pushNamedAndRemoveUntil(context, '/welcome', (_) => false),
              child: const Text('Leave guest mode'),
            ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.label, this.value, this.onTap});

  final IconData icon;
  final String label;
  final String? value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line, width: 0.5))),
        child: Row(
          children: [
            Icon(icon, size: 20, color: c.muted),
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: AppTextStyles.label)),
            if (value != null)
              Text(value!, style: AppTextStyles.k.copyWith(color: c.muted))
            else
              Icon(Icons.chevron_right_rounded, color: c.muted),
          ],
        ),
      ),
    );
  }
}
