import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_stats.dart';
import '../core/providers/app_settings.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_text_styles.dart';
import '../core/widgets/bloom.dart';

/// Three swipeable slides, shown once on first launch. Skip and the guest
/// button are always on screen.
class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> {
  final _pages = PageController();
  int _page = 0;

  static const _slides = [
    ('Tomato', 'Scan one leaf',
        'Point your camera at a sick leaf. PlantDoc names the disease in seconds, even offline.'),
    ('Potato', 'Know what to do',
        'Get clear treatment and prevention steps, and see other diseases it could be.'),
    ('Strawberry', 'Never miss a check',
        'Track your plants and get a reminder to scan each one every 14 days.'),
  ];

  bool get _last => _page == _slides.length - 1;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _goTo(int i) => _pages.animateToPage(
        i,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );

  Future<void> _leave(String route) async {
    await context.read<AppSettings>().markIntroSeen();
    if (!mounted) return;
    if (route == '/register') {
      // Register sits on top of login, so its back button lands somewhere.
      Navigator.pushReplacementNamed(context, '/welcome');
      Navigator.pushNamed(context, '/register');
    } else {
      Navigator.pushNamedAndRemoveUntil(context, route, (_) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, 8, AppSpacing.page, 20),
          child: Column(
            children: [
              SizedBox(
                height: 48,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const AppLogo(),
                    if (!_last)
                      TextButton(onPressed: () => _goTo(_slides.length - 1), child: const Text('Skip')),
                  ],
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pages,
                  itemCount: _slides.length,
                  onPageChanged: (i) => setState(() => _page = i),
                  itemBuilder: (context, i) => _Slide(slide: _slides[i]),
                ),
              ),
              Semantics(
                label: 'Slide ${_page + 1} of ${_slides.length}',
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < _slides.length; i++)
                      GestureDetector(
                        onTap: () => _goTo(i),
                        behavior: HitTestBehavior.opaque,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 10),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: i == _page ? 26 : 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: i == _page ? c.link : c.field,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (_last) ...[
                ElevatedButton(
                  onPressed: () => _leave('/register'),
                  style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                  child: const Text('Create an account'),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: () => _leave('/welcome'),
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                  child: const Text('Log in'),
                ),
                TextButton(onPressed: () => _leave('/home'), child: const Text('Continue as guest')),
              ] else
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _leave('/home'),
                        child: const FittedBox(child: Text('Continue as guest')),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(onPressed: () => _goTo(_page + 1), child: const Text('Next')),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Slide extends StatelessWidget {
  const _Slide({required this.slide});

  final (String, String, String) slide;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final (crop, title, body) = slide;
    return LayoutBuilder(
      builder: (context, box) {
        // Photo shrinks on short screens so the words always fit.
        final d = (box.maxHeight - 190).clamp(120.0, 250.0);
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: d + 28,
                  height: d + 28,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: c.green.withValues(alpha: 0.6), width: 3),
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: c.tile, width: 8),
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        AppStats.cropByName(crop).image,
                        fit: BoxFit.cover,
                        excludeFromSemantics: true,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Semantics(
                  header: true,
                  child: Text(title, textAlign: TextAlign.center, style: AppTextStyles.headline),
                ),
                const SizedBox(height: 10),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 300),
                  child: Text(body,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.k.copyWith(color: c.muted, fontSize: 15, height: 1.45)),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
