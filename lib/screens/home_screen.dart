import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/profile_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/common.dart';
import 'add_transaction_screen.dart';

class HomeScreen extends StatelessWidget {
  final void Function(int) onGoToTab;
  const HomeScreen({super.key, required this.onGoToTab});

  static String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 18) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    // Phase 1: only the student's name is real. The financial figures
    // below are still sample data until Phase 2/3.
    final profile = context.watch<ProfileProvider>().profile;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_greeting(), style: const TextStyle(fontSize: 12, color: AppColors.gray500, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text(
                          '${profile?.firstName ?? 'Student'} \ud83d\udc4b',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.ink),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(color: AppColors.gray100, borderRadius: BorderRadius.circular(12)),
                    child: Stack(
                      children: [
                        const Center(child: Icon(Icons.notifications_outlined, size: 17, color: AppColors.ink)),
                        Positioned(
                          top: 8,
                          right: 9,
                          child: Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: AppColors.red,
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.white, width: 1.5),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: AppColors.primaryGradient,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Total balance', style: TextStyle(fontSize: 11.5, color: AppColors.green200, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    const Text('RM 500.00', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: AppColors.white, letterSpacing: -0.4)),
                    const SizedBox(height: 18),
                    const Row(
                      children: [
                        Expanded(
                          child: _BalanceChip(
                            icon: Icons.arrow_downward,
                            label: 'Income',
                            value: 'RM 1,500',
                          ),
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: _BalanceChip(
                            icon: Icons.arrow_upward,
                            label: 'Expenses',
                            value: 'RM 1,000',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Monthly budget used', style: TextStyle(fontSize: 10.5, color: AppColors.green100, fontWeight: FontWeight.w600)),
                        Text('67%', style: TextStyle(fontSize: 10.5, color: AppColors.green100, fontWeight: FontWeight.w600)),
                      ],
                    ),
                    const SizedBox(height: 7),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        height: 7,
                        color: AppColors.white20,
                        child: FractionallySizedBox(
                          widthFactor: 0.67,
                          alignment: Alignment.centerLeft,
                          child: Container(color: AppColors.lime),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _QuickAction(
                      icon: Icons.arrow_downward,
                      label: 'Add income',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const AddTransactionScreen(initialIsExpense: false)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _QuickAction(
                      icon: Icons.arrow_upward,
                      label: 'Add expense',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const AddTransactionScreen(initialIsExpense: true)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _QuickAction(
                      icon: Icons.track_changes_outlined,
                      label: 'Set budget',
                      onTap: () => onGoToTab(2),
                    ),
                  ),
                ],
              ),
              SectionHeader(title: 'Recent transactions', actionLabel: 'See all', onAction: () => onGoToTab(1)),
              const TxTile(icon: Icons.coffee_outlined, name: 'Campus Cafe', meta: 'Food \u00b7 Today, 12:30pm', amount: -18.5, isIncome: false),
              const TxTile(icon: Icons.account_balance_wallet_outlined, name: 'Part-time job', meta: 'Income \u00b7 Today, 9:00am', amount: 150, isIncome: true),
              const TxTile(icon: Icons.directions_car_outlined, name: 'Grab ride', meta: 'Transport \u00b7 Yesterday', amount: -12, isIncome: false),
            ],
          ),
        ),
      ),
    );
  }
}

class _BalanceChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _BalanceChip({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(color: AppColors.white14, borderRadius: BorderRadius.circular(13)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 11, color: AppColors.green100),
              const SizedBox(width: 5),
              Text(label, style: const TextStyle(fontSize: 10.5, color: AppColors.green100, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.white)),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _QuickAction({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: AppColors.gray200),
        ),
        child: Column(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(color: AppColors.green100, borderRadius: BorderRadius.circular(11)),
              child: Icon(icon, size: 16, color: AppColors.green700),
            ),
            const SizedBox(height: 7),
            Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.ink)),
          ],
        ),
      ),
    );
  }
}
