import '../utils/date_utils.dart';
import '../utils/money.dart';

/// One allowance received by the student (rows in `allowance_periods`).
/// The period runs from [receivedDate] until [nextAllowanceDate].
class AllowancePeriod {
  final String? id;
  final String source; // key from financialSources, e.g. 'ptptn'
  final int amountCents;
  final DateTime receivedDate;
  final DateTime nextAllowanceDate;
  final int commitmentsCents;
  final int reservedSavingsCents;
  final String? note;
  final String? incomeTransactionId;

  const AllowancePeriod({
    this.id,
    required this.source,
    required this.amountCents,
    required this.receivedDate,
    required this.nextAllowanceDate,
    this.commitmentsCents = 0,
    this.reservedSavingsCents = 0,
    this.note,
    this.incomeTransactionId,
  });

  factory AllowancePeriod.fromMap(Map<String, dynamic> map) {
    return AllowancePeriod(
      id: map['id'] as String?,
      source: (map['source'] as String?) ?? 'other',
      amountCents: Money.toCents(map['amount']),
      receivedDate: AppDates.parseDb(map['received_date'] as String),
      nextAllowanceDate: AppDates.parseDb(map['next_allowance_date'] as String),
      commitmentsCents: Money.toCents(map['commitments']),
      reservedSavingsCents: Money.toCents(map['reserved_savings']),
      note: map['note'] as String?,
      incomeTransactionId: map['income_transaction_id'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    final trimmedNote = note?.trim();
    return {
      'source': source,
      'amount': Money.toDb(amountCents),
      'received_date': AppDates.toDb(receivedDate),
      'next_allowance_date': AppDates.toDb(nextAllowanceDate),
      'commitments': Money.toDb(commitmentsCents),
      'reserved_savings': Money.toDb(reservedSavingsCents),
      'note': (trimmedNote == null || trimmedNote.isEmpty) ? null : trimmedNote,
      'income_transaction_id': incomeTransactionId,
    };
  }

  AllowancePeriod copyWith({String? id, String? incomeTransactionId}) {
    return AllowancePeriod(
      id: id ?? this.id,
      source: source,
      amountCents: amountCents,
      receivedDate: receivedDate,
      nextAllowanceDate: nextAllowanceDate,
      commitmentsCents: commitmentsCents,
      reservedSavingsCents: reservedSavingsCents,
      note: note,
      incomeTransactionId: incomeTransactionId ?? this.incomeTransactionId,
    );
  }
}
