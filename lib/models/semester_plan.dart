import '../utils/date_utils.dart';
import '../utils/money.dart';

/// The student's plan for one semester (rows in `semester_plans`).
class SemesterPlan {
  final String? id;
  final String name;
  final DateTime startDate;
  final DateTime endDate;
  final int allowanceCents;
  final int ptptnScholarshipCents;
  final int tuitionCents;
  final int accommodationCents;
  final int otherCommitmentsCents;
  final int emergencySavingsCents;
  final bool isActive;

  const SemesterPlan({
    this.id,
    required this.name,
    required this.startDate,
    required this.endDate,
    this.allowanceCents = 0,
    this.ptptnScholarshipCents = 0,
    this.tuitionCents = 0,
    this.accommodationCents = 0,
    this.otherCommitmentsCents = 0,
    this.emergencySavingsCents = 0,
    this.isActive = true,
  });

  factory SemesterPlan.fromMap(Map<String, dynamic> map) {
    return SemesterPlan(
      id: map['id'] as String?,
      name: (map['name'] as String?) ?? 'Semester',
      startDate: AppDates.parseDb(map['start_date'] as String),
      endDate: AppDates.parseDb(map['end_date'] as String),
      allowanceCents: Money.toCents(map['semester_allowance']),
      ptptnScholarshipCents: Money.toCents(map['ptptn_scholarship_amount']),
      tuitionCents: Money.toCents(map['tuition_fees']),
      accommodationCents: Money.toCents(map['accommodation_fees']),
      otherCommitmentsCents: Money.toCents(map['other_commitments']),
      emergencySavingsCents: Money.toCents(map['emergency_savings']),
      isActive: (map['is_active'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name.trim(),
      'start_date': AppDates.toDb(startDate),
      'end_date': AppDates.toDb(endDate),
      'semester_allowance': Money.toDb(allowanceCents),
      'ptptn_scholarship_amount': Money.toDb(ptptnScholarshipCents),
      'tuition_fees': Money.toDb(tuitionCents),
      'accommodation_fees': Money.toDb(accommodationCents),
      'other_commitments': Money.toDb(otherCommitmentsCents),
      'emergency_savings': Money.toDb(emergencySavingsCents),
      'is_active': isActive,
    };
  }
}
