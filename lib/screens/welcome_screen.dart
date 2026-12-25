import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/form_fields.dart';
import '../widgets/language_picker.dart';
import '../widgets/pocketflow_logo.dart';
import 'login_screen.dart';
import 'register_screen.dart';

/// First screen for signed-out users.
///
/// Simplified 25/12/2026 at the developer's request: a big logo in the
/// middle, the app name, one short line and three short points, with the
/// same two buttons at the bottom.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: DecoratedBox(
        // A soft glow at the bottom, like the reference screen.
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.background, AppColors.background, AppColors.surface],
            stops: [0, 0.55, 1],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
              child: ConstrainedBox(
                // Fill the screen on tall phones, scroll on short ones.
                constraints: BoxConstraints(minHeight: (box.maxHeight - 40).clamp(0.0, double.infinity)),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Align(alignment: Alignment.centerRight, child: LanguageButton()),
                      const Spacer(),
                      const Center(child: PocketFlowLogo(size: 128, withTile: false)),
                      const SizedBox(height: 18),
                      const Text.rich(
                        TextSpan(
                          text: 'Pocket',
                          children: [TextSpan(text: 'Flow', style: TextStyle(color: AppColors.gold))],
                        ),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: AppFonts.body,
                          fontSize: 40,
                          fontWeight: FontWeight.w700,
                          color: AppColors.white,
                          letterSpacing: -0.8,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        context.s.welcomeTagline,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 15, color: AppColors.gray600),
                      ),
                      const SizedBox(height: 22),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _Point(icon: Icons.calendar_month_outlined, label: context.s.welcomePointPlan),
                          _Point(icon: Icons.today_outlined, label: context.s.welcomePointDaily),
                          _Point(icon: Icons.lightbulb_outline, label: context.s.welcomePointTips),
                        ],
                      ),
                      const Spacer(),
                      const SizedBox(height: 28),
                      PrimaryButton(
                        label: context.s.createStudentAccount,
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const RegisterScreen()),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SecondaryButton(
                        label: context.s.alreadyHaveAccountButton,
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const LoginScreen()),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A short point under the tagline, e.g. "Daily limit".
class _Point extends StatelessWidget {
  final IconData icon;
  final String label;
  const _Point({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.gold),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.ink)),
        ],
      ),
    );
  }
}
