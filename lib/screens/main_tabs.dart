import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../providers/dashboard_provider.dart';
import '../services/local_notification_service.dart';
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

  /// The tab to go back to after a shortcut opened another tab (for
  /// example Profile → Monthly budget). Null when the student picked the tab
  /// from the bottom bar, so there is nothing to go back to.
  int? _returnTo;

  /// Bottom bar: a normal tab switch.
  void _selectTab(int i) => setState(() {
        _index = i;
        _returnTo = null;
      });

  /// Shortcut from inside a screen: remember where the student came from.
  /// Going to Home never needs a way back.
  void _goToTab(int i) => setState(() {
        _returnTo = (i == 0 || i == _index) ? null : _index;
        _index = i;
      });

  void _goBack() {
    final back = _returnTo;
    if (back == null) return;
    setState(() {
      _index = back;
      _returnTo = null;
    });
  }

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
      title: context.s.turnOnRemindersTitle,
      message: context.s.turnOnRemindersMessage,
      confirmLabel: context.s.allow,
      cancelLabel: context.s.notNow,
      icon: Icons.notifications_outlined,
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
        showAppSnackBar(context, context.s.notificationsLaterHint);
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
      BudgetScreen(onBack: _index == 2 && _returnTo != null ? _goBack : null),
      const ReportsScreen(),
      ProfileScreen(onGoToTab: _goToTab),
    ];

    // Android back button follows the same "go back" as the arrow.
    return PopScope(
      canPop: _returnTo == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goBack();
      },
      child: Scaffold(
        body: IndexedStack(index: _index, children: screens),
        // Design A (25/12/2026): Material 3 NavigationBar with a pill
        // behind the active tab; colours come from navigationBarTheme.
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: _selectTab,
          destinations: [
            NavigationDestination(
                icon: const Icon(Icons.home_outlined), selectedIcon: const Icon(Icons.home_rounded), label: context.s.navHome),
            NavigationDestination(
                icon: const Icon(Icons.receipt_long_outlined),
                selectedIcon: const Icon(Icons.receipt_long),
                label: context.s.navTransactions),
            NavigationDestination(
                icon: const Icon(Icons.track_changes_outlined),
                selectedIcon: const Icon(Icons.track_changes),
                label: context.s.navBudget),
            NavigationDestination(
                icon: const Icon(Icons.bar_chart_outlined),
                selectedIcon: const Icon(Icons.bar_chart_rounded),
                label: context.s.navReports),
            NavigationDestination(
                icon: const Icon(Icons.person_outline), selectedIcon: const Icon(Icons.person_rounded), label: context.s.navProfile),
          ],
        ),
      ),
    );
  }
}
