import '../models/transaction_category.dart';
import '../models/transaction_record.dart';
import 'date_utils.dart';

// =====================================================================
// Phase 4.5: helpers that reduce typing (rule-based, no AI, unit-tested).
// =====================================================================

/// Category ids the student uses most for [type] in [transactions],
/// most frequent first, topped up with the default order.
List<String> frequentCategoryIds({
  required List<TransactionRecord> transactions,
  required List<TransactionCategory> categories,
  required String type,
  int limit = 6,
}) {
  final counts = <String, int>{};
  for (final t in transactions) {
    if (t.type == type) counts[t.categoryId] = (counts[t.categoryId] ?? 0) + 1;
  }
  final valid = categories.where((c) => c.type == type).map((c) => c.id).toList();
  final used = valid.where(counts.containsKey).toList()
    ..sort((a, b) => counts[b]!.compareTo(counts[a]!));
  final result = <String>[...used];
  for (final id in valid) {
    if (result.length >= limit) break;
    if (!result.contains(id)) result.add(id);
  }
  return result.take(limit).toList();
}

/// A one-tap button for an expense the student records often.
class QuickShortcut {
  final String title;
  final int amountCents;
  final String categoryId;
  final String categoryName;
  final String categoryIcon;
  final int count;

  const QuickShortcut({
    required this.title,
    required this.amountCents,
    required this.categoryId,
    required this.categoryName,
    required this.categoryIcon,
    required this.count,
  });
}

/// Same description + amount + category recorded at least
/// [minCount] times in the last 30 days (manual expenses only).
const int shortcutMinCount = 3;

List<QuickShortcut> findShortcuts(List<TransactionRecord> transactions, DateTime today, {int limit = 4}) {
  final from = AppDates.dateOnly(today).subtract(const Duration(days: 30));
  final groups = <String, List<TransactionRecord>>{};
  for (final t in transactions) {
    if (!t.isExpense || t.isRecurring || t.source == 'shared_expense') continue;
    if (!AppDates.isWithin(t.date, from, today)) continue;
    final key = '${t.title.trim().toLowerCase()}|${t.amountCents}|${t.categoryId}';
    groups.putIfAbsent(key, () => []).add(t);
  }
  final shortcuts = <QuickShortcut>[];
  groups.forEach((_, list) {
    if (list.length < shortcutMinCount) return;
    final t = list.first;
    shortcuts.add(QuickShortcut(
      title: t.title.trim(),
      amountCents: t.amountCents,
      categoryId: t.categoryId,
      categoryName: t.categoryName,
      categoryIcon: t.categoryIcon,
      count: list.length,
    ));
  });
  shortcuts.sort((a, b) => b.count.compareTo(a.count));
  return shortcuts.take(limit).toList();
}

/// Keywords (English and Malay) that point to a system category key.
/// Checked in this order, so more specific words come first.
const List<(String, List<String>)> _expenseKeywords = [
  ('travel_home', ['balik kampung', 'tiket bas', 'flight', 'airasia', 'tiket kapal', 'feri', 'ferry']),
  ('assignment_printing', ['print', 'printing', 'cetak', 'fotostat', 'photocopy', 'binding']),
  ('books_stationery', ['buku', 'book', 'books', 'stationery', 'pen', 'kertas', 'alat tulis']),
  ('academic_equipment', ['laptop', 'calculator', 'kalkulator', 'mouse', 'keyboard', 'pendrive']),
  ('tuition_fees', ['yuran', 'tuition', 'fees']),
  ('hostel_fees', ['kolej', 'hostel', 'asrama']),
  ('house_rental', ['sewa', 'rent', 'rental', 'rumah sewa']),
  ('utilities', ['elektrik', 'electric', 'electricity', 'tnb', 'water bill', 'bil air', 'bil api', 'syabas']),
  ('internet_data', ['data', 'topup', 'top up', 'reload', 'internet', 'wifi', 'unifi', 'celcom', 'maxis', 'digi', 'umobile', 'hotlink']),
  ('transportation', ['grab', 'bas', 'bus', 'lrt', 'mrt', 'ktm', 'train', 'teksi', 'taxi', 'petrol', 'minyak', 'parking', 'toll', 'tol', 'maxim', 'indrive']),
  ('groceries', ['grocery', 'groceries', 'mydin', 'tesco', 'lotus', 'aeon', 'speedmart', 'barang dapur', 'kedai runcit']),
  ('healthcare', ['klinik', 'clinic', 'ubat', 'medicine', 'farmasi', 'pharmacy', 'doktor', 'doctor']),
  ('personal_care', ['shampoo', 'sabun', 'soap', 'haircut', 'gunting rambut', 'guardian', 'watsons', 'toiletries']),
  ('entertainment', ['movie', 'wayang', 'gsc', 'tgv', 'netflix', 'spotify', 'game', 'karaoke', 'steam']),
  ('campus_food', ['makan', 'nasi', 'lunch', 'dinner', 'breakfast', 'sarapan', 'kopi', 'coffee', 'teh', 'roti', 'mee', 'mamak', 'cafe', 'kafe', 'food', 'burger', 'ayam', 'kfc', 'mcd', 'mcdonald']),
];

const List<(String, List<String>)> _incomeKeywords = [
  ('ptptn', ['ptptn']),
  ('scholarship', ['biasiswa', 'scholarship', 'jpa', 'mara', 'yayasan']),
  ('internship_allowance', ['internship', 'intern', 'latihan industri', 'elaun latihan']),
  ('part_time_job', ['gaji', 'salary', 'part time', 'part-time', 'parttime', 'shift', 'freelance']),
  ('family_allowance', ['mak', 'ayah', 'abah', 'ibu', 'family', 'keluarga', 'parents']),
  ('financial_aid', ['bantuan', 'aid', 'zakat', 'sumbangan']),
];

bool _containsWord(String text, String keyword) {
  final pattern = RegExp('(^|[^a-z0-9])${RegExp.escape(keyword)}(\$|[^a-z0-9])');
  return pattern.hasMatch(text);
}

/// Suggests a category for a description:
///  1. the category the student used most for the same description, else
///  2. a keyword match (e.g. "grab" -> Transportation), else null.
TransactionCategory? suggestCategory({
  required String description,
  required String type,
  required List<TransactionCategory> categories,
  required List<TransactionRecord> history,
}) {
  final text = description.trim().toLowerCase();
  if (text.length < 2) return null;
  final ofType = categories.where((c) => c.type == type).toList();
  if (ofType.isEmpty) return null;

  // 1. Learn from the student's own records.
  final counts = <String, int>{};
  for (final t in history) {
    if (t.type == type && t.title.trim().toLowerCase() == text) {
      counts[t.categoryId] = (counts[t.categoryId] ?? 0) + 1;
    }
  }
  if (counts.isNotEmpty) {
    final best = counts.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
    for (final c in ofType) {
      if (c.id == best) return c;
    }
  }

  // 2. Keywords.
  final rules = type == 'income' ? _incomeKeywords : _expenseKeywords;
  for (final (key, words) in rules) {
    if (words.any((w) => _containsWord(text, w))) {
      for (final c in ofType) {
        if (c.key == key) return c;
      }
    }
  }
  return null;
}
