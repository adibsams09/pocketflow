import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../widgets/form_fields.dart';
import 'login_screen.dart';
import 'register_screen.dart';

/// First screen for signed-out users. Makes it clear straight away that
/// MyBudget is built for university students.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(22, 26, 22, 24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: AppColors.primaryGradient,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(26),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: AppColors.lime,
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: const Icon(Icons.school_rounded, size: 26, color: AppColors.darkGreen),
                        ),
                        const SizedBox(width: 12),
                        const Text(
                          'MyBudget',
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.white, letterSpacing: -0.3),
                        ),
                      ],
                    ),
                    const SizedBox(height: 26),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.white14,
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: const Text(
                        'FOR MALAYSIAN UNIVERSITY STUDENTS',
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.lime, letterSpacing: 0.6),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Make your allowance last the whole semester.',
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.white, height: 1.25),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Plan your semester, track PTPTN, scholarship and family allowance, and know how much you can safely spend each day.',
                      style: TextStyle(fontSize: 13.5, color: AppColors.green100, height: 1.45),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              const _Feature(
                icon: Icons.calendar_month_outlined,
                title: 'Semester budget planner',
                text: 'Spread your semester funds after tuition, hostel and savings.',
              ),
              const _Feature(
                icon: Icons.account_balance_wallet_outlined,
                title: 'Smart allowance tracker',
                text: 'Get a daily spending limit until your next allowance arrives.',
              ),
              const _Feature(
                icon: Icons.lightbulb_outline,
                title: 'Student money tips',
                text: 'Short lessons on PTPTN, needs vs wants and emergency funds.',
              ),
              const SizedBox(height: 22),
              PrimaryButton(
                label: 'Create student account',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const RegisterScreen()),
                ),
              ),
              const SizedBox(height: 12),
              SecondaryButton(
                label: 'I already have an account',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Feature extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;
  const _Feature({required this.icon, required this.title, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: AppColors.limeBg, borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, size: 20, color: AppColors.green800),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.ink)),
                const SizedBox(height: 2),
                Text(text, style: const TextStyle(fontSize: 12, color: AppColors.gray600, height: 1.35)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
