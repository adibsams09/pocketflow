import '../utils/date_utils.dart';
import '../utils/money.dart';

/// A monthly spending limit (rows in `monthly_budgets`).
/// [categoryId] is null for the overall monthly limit.
class MonthlyBudget {
  final String id;
  final DateTime month; // first day of the month
  final String? categoryId;
  final int limitCents;

  // From the joined category (null for the overall budget)
  final String? categoryName;
  final String? categoryIcon;
  final String? categoryKey;

  const MonthlyBudget({
    required this.id,
    required this.month,
    required this.categoryId,
    required this.limitCents,
    this.categoryName,
    this.categoryIcon,
    this.categoryKey,
  });

  bool get isOverall => categoryId == null;

  static const selectColumns =
      'id, month, category_id, limit_amount, categories(name, icon, key)';

  factory MonthlyBudget.fromMap(Map<String, dynamic> map) {
    final category = map['categories'] as Map<String, dynamic>?;
    return MonthlyBudget(
      id: map['id'] as String,
      month: AppDates.parseDb(map['month'] as String),
      categoryId: map['category_id'] as String?,
      limitCents: Money.toCents(map['limit_amount']),
      categoryName: category?['name'] as String?,
      categoryIcon: category?['icon'] as String?,
      categoryKey: category?['key'] as String?,
    );
  }

  String get displayName => isOverall ? 'Overall monthly budget' : (categoryName ?? 'Category');
}
