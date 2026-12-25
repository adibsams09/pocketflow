import '../constants/spending_groups.dart';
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

  // Monthly bills (migration 0008), per month.
  final int internetMonthlyCents;
  final int utilitiesMonthlyCents;
  final int phoneMonthlyCents;
  final int otherMonthlyCents;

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
    this.internetMonthlyCents = 0,
    this.utilitiesMonthlyCents = 0,
    this.phoneMonthlyCents = 0,
    this.otherMonthlyCents = 0,
  });

  int get monthlyBillsCents => internetMonthlyCents + utilitiesMonthlyCents + phoneMonthlyCents + otherMonthlyCents;

  /// Days from start to end, both included (at least 1).
  int get totalDays {
    final d = AppDates.daysBetween(startDate, endDate) + 1;
    return d < 1 ? 1 : d;
  }

  /// Monthly bills for the whole semester (per month × days ÷ 30).
  int get billsForSemesterCents => monthlyBillsCents * totalDays ~/ 30;

  /// Money entered in the old "Money for this semester" section (plans made
  /// before 03/12/2026). New plans use the allowance record instead.
  bool get hasPlanFunds => allowanceCents + ptptnScholarshipCents > 0;

  /// Expense categories already counted as fixed costs in this plan, so
  /// spending in them is not deducted twice.
  Set<String> get commitmentCategoryKeys => {
        ...semesterCommitmentCategoryKeys,
        if (internetMonthlyCents > 0 || phoneMonthlyCents > 0) 'internet_data',
        if (utilitiesMonthlyCents > 0) 'utilities',
      };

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
      internetMonthlyCents: Money.toCents(map['internet_monthly']),
      utilitiesMonthlyCents: Money.toCents(map['utilities_monthly']),
      phoneMonthlyCents: Money.toCents(map['phone_monthly']),
      otherMonthlyCents: Money.toCents(map['other_monthly']),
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
      'internet_monthly': Money.toDb(internetMonthlyCents),
      'utilities_monthly': Money.toDb(utilitiesMonthlyCents),
      'phone_monthly': Money.toDb(phoneMonthlyCents),
      'other_monthly': Money.toDb(otherMonthlyCents),
    };
  }
}
