import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';

class _MonthBar {
  final String month;
  final double income;
  final double expense;
  const _MonthBar(this.month, this.income, this.expense);
}

const _monthly = [
  _MonthBar('Apr', 34, 26),
  _MonthBar('May', 40, 30),
  _MonthBar('Jun', 36, 32),
  _MonthBar('Jul', 60, 40),
];

class _CategorySpend {
  final String label;
  final int pct;
  final double value;
  final Color color;
  const _CategorySpend(this.label, this.pct, this.value, this.color);
}

const _categorySpend = [
  _CategorySpend('Food', 32, 320, AppColors.green600),
  _CategorySpend('Transport', 20, 200, AppColors.green400),
  _CategorySpend('Bills', 18, 180, AppColors.amber),
  _CategorySpend('Education', 15, 150, AppColors.gray500),
  _CategorySpend('Shopping', 10, 100, AppColors.red),
  _CategorySpend('Entertainment', 5, 50, AppColors.green900),
];

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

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
                  Text('Reports', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.ink)),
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
                    _ReportCard(
                      title: 'Income vs expense',
                      child: Column(
                        children: [
                          SizedBox(
                            height: 76,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: _monthly.map((m) {
                                return Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      SizedBox(
                                        height: 60,
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          crossAxisAlignment: CrossAxisAlignment.end,
                                          children: [
                                            Container(width: 9, height: m.income, decoration: BoxDecoration(color: AppColors.green600, borderRadius: const BorderRadius.vertical(top: Radius.circular(4)))),
                                            const SizedBox(width: 3),
                                            Container(width: 9, height: m.expense, decoration: BoxDecoration(color: AppColors.gray300, borderRadius: const BorderRadius.vertical(top: Radius.circular(4)))),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(m.month, style: const TextStyle(fontSize: 9, color: AppColors.gray500, fontWeight: FontWeight.w600)),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              _LegendDot(color: AppColors.green600, label: 'Income'),
                              SizedBox(width: 16),
                              _LegendDot(color: AppColors.gray300, label: 'Expense'),
                            ],
                          ),
                        ],
                      ),
                    ),
                    _ReportCard(
                      title: 'Spending by category',
                      child: Row(
                        children: [
                          DonutChart(
                            size: 96,
                            strokeWidth: 16,
                            data: _categorySpend.map((c) => DonutSegment(value: c.value, color: c.color)).toList(),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              children: _categorySpend.map((c) {
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 7),
                                  child: Row(
                                    children: [
                                      Container(width: 8, height: 8, decoration: BoxDecoration(color: c.color, borderRadius: BorderRadius.circular(2))),
                                      const SizedBox(width: 7),
                                      Expanded(child: Text(c.label, style: const TextStyle(fontSize: 10.5, color: AppColors.gray700, fontWeight: FontWeight.w600))),
                                      Text('${c.pct}%', style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.ink)),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Row(
                      children: const [
                        Expanded(child: _SummaryCard(k: 'Total spending', v: 'RM 1,000')),
                        SizedBox(width: 10),
                        Expanded(child: _SummaryCard(k: 'Top category', v: 'Food')),
                      ],
                    ),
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

class _ReportCard extends StatelessWidget {
  final String title;
  final Widget child;
  const _ReportCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border.all(color: AppColors.gray200),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.gray700)),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 7, height: 7, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 5),
        Text(label, style: const TextStyle(fontSize: 9.5, color: AppColors.gray600, fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String k;
  final String v;
  const _SummaryCard({required this.k, required this.v});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppColors.green50, borderRadius: BorderRadius.circular(13)),
      child: Column(
        children: [
          Text(k, style: const TextStyle(fontSize: 9.5, color: AppColors.gray600, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(v, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.green900)),
        ],
      ),
    );
  }
}
