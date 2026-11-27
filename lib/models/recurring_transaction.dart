import '../utils/date_utils.dart';
import '../utils/money.dart';

enum RecurringFrequency { weekly, monthly }

RecurringFrequency frequencyFromDb(String value) =>
    value == 'weekly' ? RecurringFrequency.weekly : RecurringFrequency.monthly;

String frequencyToDb(RecurringFrequency f) => f == RecurringFrequency.weekly ? 'weekly' : 'monthly';

String frequencyLabel(RecurringFrequency f) => f == RecurringFrequency.weekly ? 'Every week' : 'Every month';

/// A transaction that repeats (rows in `recurring_transactions`).
class RecurringTransaction {
  final String? id;
  final String type; // 'income' or 'expense'
  final String categoryId;
  final int amountCents;
  final String title;
  final String? note;
  final RecurringFrequency frequency;
  final DateTime startDate;
  final DateTime nextDueDate;
  final bool isActive;

  // From the joined category
  final String? categoryName;
  final String? categoryIcon;

  const RecurringTransaction({
    this.id,
    required this.type,
    required this.categoryId,
    required this.amountCents,
    required this.title,
    this.note,
    required this.frequency,
    required this.startDate,
    required this.nextDueDate,
    this.isActive = true,
    this.categoryName,
    this.categoryIcon,
  });

  bool get isExpense => type == 'expense';

  static const selectColumns =
      'id, type, category_id, amount, title, note, frequency, start_date, next_due_date, '
      'is_active, categories(name, icon)';

  factory RecurringTransaction.fromMap(Map<String, dynamic> map) {
    final category = map['categories'] as Map<String, dynamic>?;
    return RecurringTransaction(
      id: map['id'] as String?,
      type: map['type'] as String,
      categoryId: map['category_id'] as String,
      amountCents: Money.toCents(map['amount']),
      title: (map['title'] as String?) ?? '',
      note: map['note'] as String?,
      frequency: frequencyFromDb(map['frequency'] as String),
      startDate: AppDates.parseDb(map['start_date'] as String),
      nextDueDate: AppDates.parseDb(map['next_due_date'] as String),
      isActive: (map['is_active'] as bool?) ?? true,
      categoryName: category?['name'] as String?,
      categoryIcon: category?['icon'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    final trimmedNote = note?.trim();
    return {
      'type': type,
      'category_id': categoryId,
      'amount': Money.toDb(amountCents),
      'title': title.trim(),
      'note': (trimmedNote == null || trimmedNote.isEmpty) ? null : trimmedNote,
      'frequency': frequencyToDb(frequency),
      'start_date': AppDates.toDb(startDate),
      'next_due_date': AppDates.toDb(nextDueDate),
      'is_active': isActive,
    };
  }
}
