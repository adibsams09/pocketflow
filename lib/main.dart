import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config/env.dart';
import 'providers/dashboard_provider.dart';
import 'providers/profile_provider.dart';
import 'screens/auth_gate.dart';
import 'services/local_notification_service.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!Env.isConfigured) {
    runApp(const _ConfigMissingApp());
    return;
  }

  // Android notifications (optional: the app works if this fails).
  await LocalNotificationService.instance.init();

  await Supabase.initialize(
    url: Env.supabaseUrl,
    publishableKey: Env.supabaseAnonKey, // anon / publishable key (never the secret key)
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ProfileProvider()),
        ChangeNotifierProvider(create: (_) => DashboardProvider()),
      ],
      child: const MyBudgetApp(),
    ),
  );
}

class MyBudgetApp extends StatelessWidget {
  const MyBudgetApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MyBudget',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const AuthGate(),
    );
  }
}

/// Shown instead of crashing when the app was started without the
/// Supabase settings (see docs/SUPABASE_SETUP.md).
class _ConfigMissingApp extends StatelessWidget {
  const _ConfigMissingApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const Scaffold(
        body: SafeArea(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.settings_outlined, size: 40, color: AppColors.green700),
                SizedBox(height: 16),
                Text(
                  'Supabase is not configured',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.ink),
                ),
                SizedBox(height: 10),
                Text(
                  'Create env.json from env.example.json, then run the app with:\n\n'
                  'flutter run --dart-define-from-file=env.json\n\n'
                  'In VS Code, use the "MyBudget" launch configuration.',
                  style: TextStyle(fontSize: 14, color: AppColors.gray700, height: 1.5),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
