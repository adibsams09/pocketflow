import '../l10n/category_names.dart';

/// A transaction category (rows in `categories`).
/// System categories have `userId == null` and a stable `key`.
class TransactionCategory {
  final String id;
  final String? userId;
  final String type; // 'income' or 'expense'
  final String? key;
  final String _name;

  /// Name to show: built-in categories follow the app language.
  String get name => CategoryNames.label(key, _name);
  final String icon;
  final bool isEssential;
  final int sortOrder;

  const TransactionCategory({
    required this.id,
    required this.userId,
    required this.type,
    required this.key,
    required String name,
    required this.icon,
    required this.isEssential,
    required this.sortOrder,
  }) : _name = name;

  bool get isIncome => type == 'income';

  /// Created by the student (system categories have no owner).
  bool get isCustom => userId != null;
  bool get isExpense => type == 'expense';

  factory TransactionCategory.fromMap(Map<String, dynamic> map) {
    return TransactionCategory(
      id: map['id'] as String,
      userId: map['user_id'] as String?,
      type: map['type'] as String,
      key: map['key'] as String?,
      name: (map['name'] as String?) ?? '',
      icon: (map['icon'] as String?) ?? 'more_horiz',
      isEssential: (map['is_essential'] as bool?) ?? false,
      sortOrder: (map['sort_order'] as num?)?.toInt() ?? 0,
    );
  }
}
