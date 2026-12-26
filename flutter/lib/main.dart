import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';

import 'core/navigation/app_page_route.dart';
import 'core/navigation/main_shell.dart';
import 'core/providers/app_settings.dart';
import 'core/providers/auth_provider.dart';
import 'core/services/api_service.dart';
import 'core/services/local_accounts.dart';
import 'core/theme/app_theme.dart';
import 'features/plant_tracker/providers/plant_batch_provider.dart';
import 'features/plant_tracker/services/plant_reminder_service.dart';
import 'screens/intro_screen.dart';
import 'screens/registration_screen.dart';
import 'screens/scan_result_screen.dart';
import 'screens/scan_screen.dart';
import 'screens/welcome_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await dotenv.load(fileName: '.env');
  } catch (e) {
    debugPrint('Could not load .env file: $e');
  }

  ApiService.configure(apiBaseUrlFromEnv: dotenv.env['API_BASE_URL']);
  final accounts = await LocalAccounts.load();
  final settings = await AppSettings.load();

  await PlantReminderService.instance.initialize();
  await PlantReminderService.instance.rescheduleAll();

  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settings),
        ChangeNotifierProvider(create: (_) => AuthProvider(accounts)),
        ChangeNotifierProvider(create: (_) => PlantBatchProvider()),
      ],
      child: const PlantDocApp(),
    ),
  );
}

class PlantDocApp extends StatelessWidget {
  const PlantDocApp({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final appSettings = context.watch<AppSettings>();

    return MaterialApp(
      title: 'PlantDoc',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: appSettings.themeMode,
      initialRoute: authProvider.isAuthenticated
          ? '/home'
          : appSettings.introSeen
              ? '/welcome'
              : '/intro',
      // Status and navigation bar icons follow the theme in use.
      builder: (context, child) {
        final dark = Theme.of(context).brightness == Brightness.dark;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: Theme.of(context).scaffoldBackgroundColor,
          ),
          child: child!,
        );
      },
      onGenerateRoute: (settings) {
        final page = switch (settings.name) {
          '/intro' => const IntroScreen(),
          '/welcome' => const WelcomeScreen(),
          '/register' => const RegisterScreen(),
          // The four primary tabs live inside one shell, so they share a route.
          '/home' => const MainShell(),
          '/tracker' => const MainShell(initialIndex: 1),
          '/history' => const MainShell(initialIndex: 2),
          '/profile' => const MainShell(initialIndex: 3),
          '/scan' => const ScanScreen(),
          '/result' => const ScanResultScreen(),
          _ => null,
        };

        if (page == null) return null;

        final duration = settings.name == '/welcome'
            ? AppPageRoute.welcomeDuration
            : AppPageRoute.defaultDuration;

        return AppPageRoute.fade(page, settings: settings, duration: duration);
      },
    );
  }
}
