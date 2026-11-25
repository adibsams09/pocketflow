import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class _Category {
  final String key;
  final String label;
  final IconData icon;
  const _Category(this.key, this.label, this.icon);
}

const _categories = [
  _Category('food', 'Food', Icons.coffee_outlined),
  _Category('transport', 'Transport', Icons.directions_car_outlined),
  _Category('education', 'Education', Icons.menu_book_outlined),
  _Category('shopping', 'Shopping', Icons.shopping_bag_outlined),
  _Category('bills', 'Bills', Icons.description_outlined),
  _Category('entertainment', 'Fun', Icons.movie_outlined),
  _Category('other', 'Other', Icons.more_horiz),
];

class AddTransactionScreen extends StatefulWidget {
  final bool initialIsExpense;
  const AddTransactionScreen({super.key, this.initialIsExpense = true});

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  late bool _isExpense = widget.initialIsExpense;
  String _category = 'food';
  final _amountController = TextEditingController(text: '45.00');
  final _noteController = TextEditingController(text: 'Lunch with course mates');

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 6),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(color: AppColors.gray100, borderRadius: BorderRadius.circular(11)),
                      child: const Icon(Icons.arrow_back, size: 16, color: AppColors.ink),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text('Add transaction', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.ink)),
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
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(color: AppColors.gray100, borderRadius: BorderRadius.circular(14)),
                      child: Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () => setState(() => _isExpense = false),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                decoration: BoxDecoration(
                                  color: !_isExpense ? AppColors.green700 : Colors.transparent,
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  'Income',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: !_isExpense ? AppColors.white : AppColors.gray500,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: GestureDetector(
                              onTap: () => setState(() => _isExpense = true),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                decoration: BoxDecoration(
                                  color: _isExpense ? AppColors.red : Colors.transparent,
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  'Expense',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: _isExpense ? AppColors.white : AppColors.gray500,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 26),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(bottom: 8),
                          child: Text('RM', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.gray500)),
                        ),
                        const SizedBox(width: 6),
                        SizedBox(
                          width: 150,
                          child: TextField(
                            controller: _amountController,
                            textAlign: TextAlign.center,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w800, color: AppColors.ink),
                            decoration: const InputDecoration(border: InputBorder.none, isDense: true),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    const Text('Category', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.gray700)),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 12,
                      runSpacing: 14,
                      children: _categories.map((c) {
                        final selected = _category == c.key;
                        return SizedBox(
                          width: 62,
                          child: GestureDetector(
                            onTap: () => setState(() => _category = c.key),
                            child: Column(
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: selected ? AppColors.green100 : AppColors.gray100,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: selected ? AppColors.green600 : Colors.transparent, width: 1.6),
                                  ),
                                  child: Icon(c.icon, size: 18, color: selected ? AppColors.green700 : AppColors.gray600),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  c.label,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                                    color: selected ? AppColors.green800 : AppColors.gray600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    _RowField(icon: Icons.calendar_today_outlined, child: const Text('27 Jul 2026', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.ink))),
                    const SizedBox(height: 12),
                    _RowField(
                      icon: Icons.edit_note_outlined,
                      child: TextField(
                        controller: _noteController,
                        style: const TextStyle(fontSize: 13.5, color: AppColors.ink),
                        decoration: const InputDecoration(
                          hintText: 'Add a note (optional)',
                          hintStyle: TextStyle(color: AppColors.gray500),
                          border: InputBorder.none,
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(height: 26),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.green700,
                          foregroundColor: AppColors.white,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                          elevation: 0,
                        ),
                        child: const Text('Save transaction', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                      ),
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

class _RowField extends StatelessWidget {
  final IconData icon;
  final Widget child;
  const _RowField({required this.icon, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.gray100,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.gray300, width: 1.4),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.gray500),
          const SizedBox(width: 10),
          Expanded(child: child),
        ],
      ),
    );
  }
}
