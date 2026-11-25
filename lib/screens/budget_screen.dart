import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';

class _CategoryBudget {
  final String label;
  final IconData icon;
  final double spent;
  final double budget;
  final Color color;
  const _CategoryBudget(this.label, this.icon, this.spent, this.budget, this.color);
}

const _categoryBudgets = [
  _CategoryBudget('Food', Icons.coffee_outlined, 320, 400, AppColors.amber),
  _CategoryBudget('Transport', Icons.directions_car_outlined, 150, 250, AppColors.green600),
  _CategoryBudget('Education', Icons.menu_book_outlined, 120, 200, AppColors.green600),
  _CategoryBudget('Entertainment', Icons.movie_outlined, 50, 50, AppColors.red),
];

class BudgetScreen extends StatelessWidget {
  const BudgetScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: const [
                  Text('Budget', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.ink)),
                  MonthPill(label: 'Jul 2026'),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.green50,
                        border: Border.all(color: AppColors.green100),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          const ProgressRing(pct: 80, color: AppColors.green600, label: '80%', sublabel: 'USED'),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: const [
                                _OverviewLine(k: 'Total budget', v: 'RM 1,200'),
                                SizedBox(height: 6),
                                _OverviewLine(k: 'Spent', v: 'RM 960'),
                                SizedBox(height: 6),
                                _OverviewLine(k: 'Remaining', v: 'RM 240', vColor: AppColors.green700),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.amberBg,
                        border: Border.all(color: const Color(0xFFF0DBAE)),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Icon(Icons.warning_amber_outlined, size: 16, color: AppColors.amber),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              "You've used 80% of your monthly Food budget. Slow down on cafe runs this week.",
                              style: TextStyle(fontSize: 11.5, color: Color(0xFF7A5518), fontWeight: FontWeight.w600, height: 1.4),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.only(top: 20, bottom: 10),
                      child: Text('Category budgets', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.gray700)),
                    ),
                    ..._categoryBudgets.map((c) {
                      final pct = (c.spent / c.budget).clamp(0, 1).toDouble();
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 15),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 27,
                                  height: 27,
                                  decoration: BoxDecoration(color: AppColors.gray100, borderRadius: BorderRadius.circular(9)),
                                  child: Icon(c.icon, size: 13, color: AppColors.gray600),
                                ),
                                const SizedBox(width: 9),
                                Expanded(
                                  child: Text(c.label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.ink)),
                                ),
                                Text(
                                  'RM ${c.spent.toStringAsFixed(0)} / ${c.budget.toStringAsFixed(0)}',
                                  style: const TextStyle(fontSize: 11, color: AppColors.gray500, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                            const SizedBox(height: 7),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Container(
                                height: 8,
                                color: AppColors.gray200,
                                child: FractionallySizedBox(
                                  widthFactor: pct,
                                  alignment: Alignment.centerLeft,
                                  child: Container(color: c.color),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OverviewLine extends StatelessWidget {
  final String k;
  final String v;
  final Color? vColor;
  const _OverviewLine({required this.k, required this.v, this.vColor});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(k, style: const TextStyle(fontSize: 11.5, color: AppColors.gray600, fontWeight: FontWeight.w600)),
        Text(v, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: vColor ?? AppColors.ink)),
      ],
    );
  }
}
