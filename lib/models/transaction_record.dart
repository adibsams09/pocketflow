import '../utils/date_utils.dart';
import '../utils/money.dart';

/// An income or expense record (rows in `transactions`), including a few
/// fields from its category so lists and insights do not need extra queries.
class TransactionRecord {
  final String id;
  final String type; // 'income' or 'expense'
  final String categoryId;
  final int amountCents;
  final String title;
  final String? note;
  final DateTime date;

  // From the joined category
  final String categoryName;
  final String? categoryKey;
  final String categoryIcon;
  final bool isEssential;

  const TransactionRecord({
    required this.id,
    required this.type,
    required this.categoryId,
    required this.amountCents,
    required this.title,
    required this.note,
    required this.date,
    required this.categoryName,
    required this.categoryKey,
    required this.categoryIcon,
    required this.isEssential,
  });

  bool get isIncome => type == 'income';
  bool get isExpense => type == 'expense';

  /// Columns to request from Supabase (with the category joined in).
  static const selectColumns =
      'id, type, category_id, amount, title, note, transaction_date, created_at, '
      'categories(key, name, icon, is_essential)';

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
      categoryName: (category?['name'] as String?) ?? 'Other',
      categoryKey: category?['key'] as String?,
      categoryIcon: (category?['icon'] as String?) ?? 'more_horiz',
      isEssential: (category?['is_essential'] as bool?) ?? false,
    );
  }

  /// Data for inserting a new transaction.
  static Map<String, dynamic> insertMap({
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
