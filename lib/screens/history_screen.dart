import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../widgets/common.dart';

class _TxGroup {
  final String date;
  final List<_Tx> items;
  const _TxGroup(this.date, this.items);
}

class _Tx {
  final IconData icon;
  final String name;
  final String meta;
  final double amount;
  final bool isIncome;
  const _Tx(this.icon, this.name, this.meta, this.amount, this.isIncome);
}

const _groups = [
  _TxGroup('Today, 27 Jul', [
    _Tx(Icons.coffee_outlined, 'Campus Cafe', 'Food \u00b7 12:30pm', -18.5, false),
    _Tx(Icons.account_balance_wallet_outlined, 'Part-time job', 'Income \u00b7 9:00am', 150, true),
  ]),
  _TxGroup('Yesterday, 26 Jul', [
    _Tx(Icons.directions_car_outlined, 'Grab ride', 'Transport \u00b7 6:45pm', -12, false),
    _Tx(Icons.menu_book_outlined, 'Textbook store', 'Education \u00b7 2:15pm', -85, false),
  ]),
  _TxGroup('24 Jul', [
    _Tx(Icons.description_outlined, 'TNB electricity bill', 'Bills \u00b7 10:00am', -60, false),
  ]),
];

const _filters = ['All', 'Income', 'Expense', 'This month'];

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String _activeFilter = 'All';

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
                children: [
                  const Text('Transactions', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.ink)),
                  Row(
                    children: [
                      _HeaderIconButton(icon: Icons.search, onTap: () {}),
                      const SizedBox(width: 8),
                      _HeaderIconButton(icon: Icons.filter_list, onTap: () {}),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 4),
                decoration: BoxDecoration(color: AppColors.gray100, borderRadius: BorderRadius.circular(13)),
                child: const Row(
                  children: [
                    Icon(Icons.search, size: 16, color: AppColors.gray500),
                    SizedBox(width: 9),
                    Expanded(
                      child: TextField(
                        style: TextStyle(fontSize: 12.5, color: AppColors.ink),
                        decoration: InputDecoration(
                          hintText: 'Search transactions',
                          hintStyle: TextStyle(color: AppColors.gray500, fontSize: 12.5),
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(vertical: 10),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
              child: Row(
                children: _filters.map((f) {
                  final active = f == _activeFilter;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: () => setState(() => _activeFilter = f),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                        decoration: BoxDecoration(
                          color: active ? AppColors.green700 : AppColors.gray100,
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: Text(
                          f,
                          style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: active ? AppColors.white : AppColors.gray600),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
                children: _groups.map((group) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 14, bottom: 6),
                        child: Text(
                          group.date.toUpperCase(),
                          style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.gray500, letterSpacing: 0.4),
                        ),
                      ),
                      ...group.items.map((tx) => TxTile(icon: tx.icon, name: tx.name, meta: tx.meta, amount: tx.amount, isIncome: tx.isIncome)),
                    ],
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _HeaderIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(color: AppColors.gray100, borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, size: 15, color: AppColors.ink),
      ),
    );
  }
}
