import '../l10n/app_strings.dart';
import '../utils/money.dart';

/// Types offered by the Shared Expense Calculator (match the DB check).
class SharedExpenseType {
  final String key;
  final String _labelEn;
  final String _labelMs;

  /// Label in the app language.
  String get label => S.current.bm ? _labelMs : _labelEn;

  /// Expense category suggested when saving "my share".
  final String categoryKey;
  const SharedExpenseType(this.key, this._labelEn, this._labelMs, this.categoryKey);
}

const List<SharedExpenseType> sharedExpenseTypes = [
  SharedExpenseType('house_rental', 'House rental', 'Sewa rumah', 'house_rental'),
  SharedExpenseType('electricity', 'Electricity bill', 'Bil elektrik', 'utilities'),
  SharedExpenseType('water', 'Water bill', 'Bil air', 'utilities'),
  SharedExpenseType('internet', 'Internet bill', 'Bil internet', 'internet_data'),
  SharedExpenseType('groceries', 'Groceries', 'Barang dapur', 'groceries'),
  SharedExpenseType('group_meal', 'Group meal', 'Makan berkumpulan', 'campus_food'),
  SharedExpenseType('group_assignment', 'Group assignment', 'Tugasan berkumpulan', 'assignment_printing'),
  SharedExpenseType('other', 'Other', 'Lain-lain', 'other_expense'),
];

SharedExpenseType sharedExpenseTypeFor(String key) =>
    sharedExpenseTypes.firstWhere((t) => t.key == key, orElse: () => sharedExpenseTypes.last);

/// A saved calculation (rows in `shared_expenses`).
class SharedExpense {
  final String id;
  final String description;
  final String expenseType;
  final int totalCents;
  final int participants;
  final int shareCents;
  final DateTime createdAt;

  /// Id of the expense record created for "my share", if any.
  final String? savedTransactionId;

  const SharedExpense({
    required this.id,
    required this.description,
    required this.expenseType,
    required this.totalCents,
    required this.participants,
    required this.shareCents,
    required this.createdAt,
    required this.savedTransactionId,
  });

  bool get isSavedAsExpense => savedTransactionId != null;

  /// Includes the linked transaction (reverse join on shared_expense_id).
  static const selectColumns =
      'id, description, expense_type, total_amount, participants, share_amount, created_at, transactions(id)';

  factory SharedExpense.fromMap(Map<String, dynamic> map) {
    final linked = (map['transactions'] as List<dynamic>?) ?? const [];
    return SharedExpense(
      id: map['id'] as String,
      description: (map['description'] as String?) ?? '',
      expenseType: (map['expense_type'] as String?) ?? 'other',
      totalCents: Money.toCents(map['total_amount']),
      participants: (map['participants'] as num?)?.toInt() ?? 2,
      shareCents: Money.toCents(map['share_amount']),
      createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
      savedTransactionId:
          linked.isEmpty ? null : (linked.first as Map<String, dynamic>)['id'] as String?,
    );
  }
}
