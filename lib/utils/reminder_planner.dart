import '../models/notification_settings.dart';
import '../models/recurring_transaction.dart';
import '../models/savings_goal.dart';
import '../models/semester_plan.dart';
import 'money.dart';

/// One reminder to schedule on the phone.
class PlannedReminder {
  final int id;
  final String title;
  final String body;

  /// Local date and time to show it.
  final DateTime when;

  /// True for the daily reminder (repeats every day at the same time).
  final bool repeatsDaily;

  const PlannedReminder({
    required this.id,
    required this.title,
    required this.body,
    required this.when,
    this.repeatsDaily = false,
  });
}

/// Notification ids: 1 = daily reminder, 1000+ = other reminders.
const int dailyReminderId = 1;
const int maxPlannedReminders = 40;

/// Stable number from a text key (FNV-1a), so the same reminder always
/// gets the same id and is replaced instead of duplicated.
int stableId(String key, {int base = 1000, int range = 1000000}) {
  var hash = 0x811c9dc5;
  for (final unit in key.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  return base + hash % range;
}

/// Works out which reminders should be scheduled from [now] on.
///  - daily reminder at the chosen time (if turned on)
///  - 8:00 am the day before a recurring transaction (next 30 days)
///  - 9:00 am the day before a savings goal's target date
///  - 9:00 am seven days before the semester ends
/// Nothing is planned when notifications are turned off.
List<PlannedReminder> planReminders({
  required DateTime now,
  required NotificationSettings settings,
  required List<RecurringTransaction> recurring,
  required List<SavingsGoal> goals,
  SemesterPlan? semesterPlan,
}) {
  if (!settings.enabled) return const [];
  final result = <PlannedReminder>[];

  if (settings.dailyReminderEnabled) {
    var first = DateTime(now.year, now.month, now.day, settings.hour, settings.minute);
    if (!first.isAfter(now)) first = first.add(const Duration(days: 1));
    result.add(PlannedReminder(
      id: dailyReminderId,
      title: 'Did you spend anything today?',
      body: 'Take 10 seconds to record today\'s spending in MyBudget.',
      when: first,
      repeatsDaily: true,
    ));
  }

  final horizon = now.add(const Duration(days: 30));
  for (final r in recurring) {
    if (!r.isActive || r.id == null) continue;
    final due = r.nextDueDate;
    final when = DateTime(due.year, due.month, due.day - 1, 8);
    if (!when.isAfter(now) || when.isAfter(horizon)) continue;
    result.add(PlannedReminder(
      id: stableId('recurring:${r.id}:${due.toIso8601String()}'),
      title: 'Tomorrow: ${r.title}',
      body: '${r.isExpense ? 'Expense' : 'Income'} of ${Money.format(r.amountCents)} will be recorded tomorrow.',
      when: when,
    ));
  }

  for (final g in goals) {
    final target = g.targetDate;
    if (target == null || g.isCompleted || g.isReached) continue;
    final when = DateTime(target.year, target.month, target.day - 1, 9);
    if (!when.isAfter(now)) continue;
    result.add(PlannedReminder(
      id: stableId('savings:${g.id}:${target.toIso8601String()}'),
      title: '${g.name}: target date is tomorrow',
      body: '${Money.format(g.remainingCents)} still to save. Every little bit counts!',
      when: when,
    ));
  }

  final plan = semesterPlan;
  if (plan != null && plan.id != null) {
    final end = plan.endDate;
    final when = DateTime(end.year, end.month, end.day - 7, 9);
    if (when.isAfter(now)) {
      result.add(PlannedReminder(
        id: stableId('semester:${plan.id}:${end.toIso8601String()}'),
        title: '${plan.name} ends in 7 days',
        body: 'Review your spending and plan your budget for next semester.',
        when: when,
      ));
    }
  }

  // Keep the daily reminder first, then the soonest others, within the cap.
  final daily = result.where((r) => r.repeatsDaily).toList();
  final others = result.where((r) => !r.repeatsDaily).toList()..sort((a, b) => a.when.compareTo(b.when));
  final room = maxPlannedReminders - daily.length;
  return [...daily, ...(others.length > room ? others.sublist(0, room) : others)];
}
