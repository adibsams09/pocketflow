import '../utils/date_utils.dart';
import '../utils/money.dart';

/// Money added to a savings goal (rows in `savings_contributions`).
class SavingsContribution {
  final String id;
  final String goalId;
  final int amountCents;
  final DateTime date;
  final String? note;

  const SavingsContribution({
    required this.id,
    required this.goalId,
    required this.amountCents,
    required this.date,
    required this.note,
  });

  factory SavingsContribution.fromMap(Map<String, dynamic> map) {
    return SavingsContribution(
      id: map['id'] as String,
      goalId: map['goal_id'] as String,
      amountCents: Money.toCents(map['amount']),
      date: AppDates.parseDb(map['contribution_date'] as String),
      note: map['note'] as String?,
    );
  }
}
