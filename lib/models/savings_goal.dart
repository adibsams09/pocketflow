import '../utils/date_utils.dart';
import '../utils/money.dart';

/// A savings goal (rows in `savings_goals`). [savedCents] is the total of
/// its contributions, loaded together with the goal.
class SavingsGoal {
  final String id;
  final String name;
  final String? templateKey;
  final int targetCents;
  final DateTime? targetDate;
  final bool isCompleted;
  final int savedCents;

  const SavingsGoal({
    required this.id,
    required this.name,
    required this.templateKey,
    required this.targetCents,
    required this.targetDate,
    required this.isCompleted,
    required this.savedCents,
  });

  /// Select goals with their contribution amounts embedded.
  static const selectColumns = '*, savings_contributions(amount)';

  factory SavingsGoal.fromMap(Map<String, dynamic> map) {
    final contributions = (map['savings_contributions'] as List<dynamic>?) ?? const [];
    var saved = 0;
    for (final c in contributions) {
      saved += Money.toCents((c as Map<String, dynamic>)['amount']);
    }
    final targetDate = map['target_date'] as String?;
    return SavingsGoal(
      id: map['id'] as String,
      name: (map['name'] as String?) ?? '',
      templateKey: map['template_key'] as String?,
      targetCents: Money.toCents(map['target_amount']),
      targetDate: targetDate == null ? null : AppDates.parseDb(targetDate),
      isCompleted: (map['is_completed'] as bool?) ?? false,
      savedCents: saved,
    );
  }

  int get remainingCents => targetCents - savedCents > 0 ? targetCents - savedCents : 0;

  /// Progress from 0.0 to 1.0.
  double get progress {
    if (targetCents <= 0) return 0.0;
    final p = savedCents / targetCents;
    return p > 1 ? 1.0 : p;
  }

  bool get isReached => savedCents >= targetCents;
}
