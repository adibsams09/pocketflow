import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../providers/dashboard_provider.dart';
import '../providers/profile_provider.dart';
import '../services/auth_service.dart';
import 'main_tabs.dart';
import 'welcome_screen.dart';

/// The app's first route. Shows the Welcome screen when signed out and
/// the main tabs when signed in, and switches automatically when the
/// Supabase session changes (login, logout, session expiry).
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final _authService = AuthService();
  StreamSubscription<AuthState>? _subscription;
  Session? _session;

  @override
  void initState() {
    super.initState();
    _session = _authService.currentSession;

    // Load the profile after the first frame (not during build).
    final existing = _session;
    if (existing != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.read<ProfileProvider>().loadFor(existing.user.id);
        context.read<DashboardProvider>().loadFor(existing.user.id);
      });
    }

    _subscription = _authService.authStateChanges.listen(
      _onAuthStateChanged,
      onError: (Object error) => debugPrint('Auth state error: $error'),
    );
  }

  void _onAuthStateChanged(AuthState state) {
    if (!mounted) return;
    final session = state.session;

    // Forgot password: checking the emailed code signs in for a moment.
    // Stay on the login screens; AuthService signs out right after.
    if (session != null && (AuthService.recoveringPassword || _authService.currentSession == null)) return;

    final profileProvider = context.read<ProfileProvider>();
    final dashboardProvider = context.read<DashboardProvider>();

    if (session == null) {
      profileProvider.clear();
      dashboardProvider.clear();
    } else {
      profileProvider.loadFor(session.user.id);
      dashboardProvider.loadFor(session.user.id);
    }

    setState(() => _session = session);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _session == null ? const WelcomeScreen() : const MainTabs();
  }
}
