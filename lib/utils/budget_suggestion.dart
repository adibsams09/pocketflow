import '../l10n/app_strings.dart';

// =====================================================================
// Phase 4.5: starting budget suggestion for the setup wizard.
// These percentages are a rule-based starting point approved for the
// FYP (not research figures). Students can change every amount.
// =====================================================================

class SuggestedPart {
  final String categoryKey;
  final int percent;
  const SuggestedPart(this.categoryKey, this.percent);
}

class SuggestedGroup {
  final String groupKey;
  final String _label;

  /// Label in the app language.
  String get label => S.current.bm ? (_labelsMs[groupKey] ?? _label) : _label;
  static const _labelsMs = {
    'food': 'Makanan',
    'transport': 'Pengangkutan',
    'living': 'Kolej & Kediaman',
    'academic': 'Akademik',
    'entertainment': 'Hiburan',
    'others': 'Lain-lain (penampan)',
  };
  final int percent;

  /// Category budgets created for this group. "Others" has none: it is
  /// a buffer kept inside the overall monthly budget.
  final List<SuggestedPart> parts;
  const SuggestedGroup(this.groupKey, this._label, this.percent, this.parts);
}

const List<SuggestedGroup> suggestedGroups = [
  SuggestedGroup('food', 'Food', 40, [SuggestedPart('campus_food', 30), SuggestedPart('groceries', 10)]),
  SuggestedGroup('transport', 'Transport', 15, [SuggestedPart('transportation', 12), SuggestedPart('travel_home', 3)]),
  SuggestedGroup('living', 'College & Living', 15,
      [SuggestedPart('internet_data', 5), SuggestedPart('personal_care', 5), SuggestedPart('utilities', 5)]),
  SuggestedGroup('academic', 'Academic', 10,
      [SuggestedPart('books_stationery', 5), SuggestedPart('assignment_printing', 5)]),
  SuggestedGroup('entertainment', 'Entertainment', 10, [SuggestedPart('entertainment', 10)]),
  SuggestedGroup('others', 'Others (buffer)', 10, []),
];

/// [percent] of [monthlyCents], rounded down to whole ringgit.
int percentOf(int monthlyCents, int percent) {
  final cents = monthlyCents * percent ~/ 100;
  return cents ~/ 100 * 100;
}

/// Category key -> suggested monthly limit (sen). Zero amounts are left out.
Map<String, int> suggestCategoryBudgets(int monthlyCents) {
  final result = <String, int>{};
  for (final g in suggestedGroups) {
    for (final p in g.parts) {
      final cents = percentOf(monthlyCents, p.percent);
      if (cents > 0) result[p.categoryKey] = cents;
    }
  }
  return result;
}
