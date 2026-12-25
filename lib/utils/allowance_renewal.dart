import '../models/allowance_period.dart';
import 'date_utils.dart';

/// Whole number of months from [a] to [b] when [b] is exactly that many
/// months later (e.g. 1 Nov -> 1 Dec = 1). Otherwise null.
int? wholeMonthsBetween(DateTime a, DateTime b) {
  final months = (b.year - a.year) * 12 + (b.month - a.month);
  if (months < 1) return null;
  final shifted = AppDates.addMonths(a, months);
  return AppDates.daysBetween(shifted, b) == 0 ? months : null;
}

/// The end date of a renewed period that starts on [start] and is as long
/// as [previous] (same number of months if it was month-based, otherwise
/// the same number of days).
DateTime renewedEnd(AllowancePeriod previous, DateTime start) {
  final months = wholeMonthsBetween(previous.receivedDate, previous.nextAllowanceDate);
  if (months != null) return AppDates.addMonths(start, months);
  final days = AppDates.daysBetween(previous.receivedDate, previous.nextAllowanceDate);
  return start.add(Duration(days: days < 1 ? 1 : days));
}

/// Maximum allowances created in one go (if the app was not opened for a while).
const int maxRenewalsPerRun = 3;

/// Allowance periods to create now for an auto-renewing allowance.
/// Each new period starts on the previous next-allowance date, copies the
/// amount, commitments, reserved savings and source, and keeps renewing.
/// Nothing is created when auto-renew is off or the date has not come yet.
List<AllowancePeriod> planRenewals(AllowancePeriod latest, DateTime today, {int max = maxRenewalsPerRun}) {
  final day = AppDates.dateOnly(today);
  final result = <AllowancePeriod>[];
  if (!latest.autoRenew) return result;

  var previous = latest;
  while (!previous.nextAllowanceDate.isAfter(day) && result.length < max) {
    final start = previous.nextAllowanceDate;
    final next = AllowancePeriod(
      source: latest.source,
      amountCents: latest.amountCents,
      receivedDate: start,
      nextAllowanceDate: renewedEnd(previous, start),
      commitmentsCents: latest.commitmentsCents,
      reservedSavingsCents: latest.reservedSavingsCents,
      note: latest.note,
      autoRenew: true,
    );
    result.add(next);
    previous = next;
  }
  return result;
}

/// Spendable allowance converted to one month (for budget suggestions).
int monthlySpendableCents(AllowancePeriod a) {
  final spendable = a.amountCents - a.commitmentsCents - a.reservedSavingsCents;
  if (spendable <= 0) return 0;
  final months = wholeMonthsBetween(a.receivedDate, a.nextAllowanceDate);
  if (months != null) return spendable ~/ months;
  final days = AppDates.daysBetween(a.receivedDate, a.nextAllowanceDate);
  return days < 1 ? spendable : spendable * 30 ~/ days;
}
