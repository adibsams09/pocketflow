import '../l10n/category_names.dart';
import '../l10n/app_strings.dart';
import '../utils/date_utils.dart';
import '../utils/money.dart';

/// An income or expense record (rows in `transactions`), including a few
/// fields from its category so lists and insights do not need extra queries.
class TransactionRecord {
  final String id;
  final String type; // 'income' or 'expense'
  final String categoryId;
  final int amountCents;
  final String _title;

  /// A title that is just a built-in category name follows the app language.
  String get title => CategoryNames.title(categoryKey, _title);
  final String? note;
  final DateTime date;

  // From the joined category
  final String _categoryName;
  String get categoryName => CategoryNames.label(categoryKey, _categoryName);
  final String? categoryKey;
  final String categoryIcon;
  final bool isEssential;

  /// 'manual', 'shared_expense' or 'recurring'
  final String source;

  /// Set when this record was generated from a recurring item.
  final String? recurringId;

  const TransactionRecord({
    required this.id,
    required this.type,
    required this.categoryId,
    required this.amountCents,
    required String title,
    required this.note,
    required this.date,
    required String categoryName,
    required this.categoryKey,
    required this.categoryIcon,
    required this.isEssential,
    this.source = 'manual',
    this.recurringId,
  })  : _title = title,
        _categoryName = categoryName;

  bool get isIncome => type == 'income';
  bool get isExpense => type == 'expense';

  /// Columns to request from Supabase (with the category joined in).
  static const selectColumns =
      'id, type, category_id, amount, title, note, transaction_date, created_at, '
      'source, recurring_id, categories(key, name, icon, is_essential)';

  factory TransactionRecord.fromMap(Map<String, dynamic> map) {
    final category = map['categories'] as Map<String, dynamic>?;
    return TransactionRecord(
      id: map['id'] as String,
      type: map['type'] as String,
      categoryId: map['category_id'] as String,
      amountCents: Money.toCents(map['amount']),
      title: (map['title'] as String?) ?? '',
      note: map['note'] as String?,
      date: AppDates.parseDb(map['transaction_date'] as String),
      categoryName: (category?['name'] as String?) ?? S.current.otherCategory,
      categoryKey: category?['key'] as String?,
      categoryIcon: (category?['icon'] as String?) ?? 'more_horiz',
      isEssential: (category?['is_essential'] as bool?) ?? false,
      source: (map['source'] as String?) ?? 'manual',
      recurringId: map['recurring_id'] as String?,
    );
  }

  bool get isRecurring => recurringId != null || source == 'recurring';

  /// Data for inserting a new transaction.
  static Map<String, dynamic> insertMap({
    required String type,
    required String categoryId,
    required int amountCents,
    required String title,
    String? note,
    required DateTime date,
    String? recurringId,
    String? sharedExpenseId,
  }) {
    final trimmedNote = note?.trim();
    final source = recurringId != null
        ? 'recurring'
        : (sharedExpenseId != null ? 'shared_expense' : null);
    return {
      'type': type,
      'category_id': categoryId,
      'amount': Money.toDb(amountCents),
      'title': title.trim(),
      'note': (trimmedNote == null || trimmedNote.isEmpty) ? null : trimmedNote,
      'transaction_date': AppDates.toDb(date),
      if (source != null) 'source': source,
      if (recurringId != null) 'recurring_id': recurringId,
      if (sharedExpenseId != null) 'shared_expense_id': sharedExpenseId,
    };
  }

  /// Data for editing an existing transaction (source and links unchanged).
  static Map<String, dynamic> updateMap({
    required String type,
    required String categoryId,
    required int amountCents,
    required String title,
    String? note,
    required DateTime date,
  }) {
    final trimmedNote = note?.trim();
    return {
      'type': type,
      'category_id': categoryId,
      'amount': Money.toDb(amountCents),
      'title': title.trim(),
      'note': (trimmedNote == null || trimmedNote.isEmpty) ? null : trimmedNote,
      'transaction_date': AppDates.toDb(date),
    };
  }
}
