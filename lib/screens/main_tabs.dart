import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/dashboard_provider.dart';
import '../services/local_notification_service.dart';
import '../theme/app_colors.dart';
import '../widgets/form_fields.dart';
import 'budget_screen.dart';
import 'history_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'reports_screen.dart';

class MainTabs extends StatefulWidget {
  const MainTabs({super.key});

  @override
  State<MainTabs> createState() => _MainTabsState();
}

class _MainTabsState extends State<MainTabs> {
  int _index = 0;
  bool _permissionChecked = false;

  void _goToTab(int i) => setState(() => _index = i);

  /// Once per app session, after the dashboard has loaded: if phone
  /// notifications are on in the settings but Android has not allowed
  /// them yet, explain why and ask. Saying "Not now" (or denying) turns the
  /// setting off so the student is not asked again.
  Future<void> _maybeAskNotificationPermission() async {
    final dashboard = context.read<DashboardProvider>();
    if (!dashboard.notificationSettings.enabled) return;
    final service = LocalNotificationService.instance;
    if (await service.areEnabled()) return;
    if (!mounted) return;

    final wants = await showConfirmDialog(
      context,
      title: 'Turn on reminders?',
      message: 'MyBudget can notify you when you reach 80% of a budget, when your allowance runs low, '
          'and remind you each evening to record your spending.',
      confirmLabel: 'Allow',
    );
    if (!mounted) return;

    final allowed = wants && await service.requestPermission();
    if (!mounted) return;
    if (!allowed) {
      try {
        await dashboard.saveNotificationSettings(dashboard.notificationSettings.copyWith(enabled: false));
      } catch (_) {
        // Not critical: the student can change this in Profile later.
      }
      if (mounted) {
        showAppSnackBar(context, 'You can turn on notifications later in Profile → Notification settings.');
      }
    } else {
      // Schedule reminders now that they are allowed.
      await dashboard.saveNotificationSettings(dashboard.notificationSettings);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dashboard = context.watch<DashboardProvider>();
    if (!_permissionChecked && dashboard.data != null) {
      _permissionChecked = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _maybeAskNotificationPermission();
      });
    }

    final screens = [
      HomeScreen(onGoToTab: _goToTab),
      const HistoryScreen(),
      const BudgetScreen(),
      const ReportsScreen(),
      ProfileScreen(onGoToTab: _goToTab),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: screens),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        onTap: _goToTab,
        type: BottomNavigationBarType.fixed,
        backgroundColor: AppColors.white,
        selectedItemColor: AppColors.green700,
        unselectedItemColor: AppColors.gray500,
        selectedLabelStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
        unselectedLabelStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
        elevation: 0,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_outlined), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.receipt_long_outlined), label: 'Transactions'),
          BottomNavigationBarItem(icon: Icon(Icons.track_changes_outlined), label: 'Budget'),
          BottomNavigationBarItem(icon: Icon(Icons.bar_chart_outlined), label: 'Reports'),
          BottomNavigationBarItem(icon: Icon(Icons.person_outline), label: 'Profile'),
        ],
      ),
    );
  }
}
