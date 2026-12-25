import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../theme/app_colors.dart';

/// Student spending groups used by Spending Insights.
/// Each system expense category (by its `key`) belongs to one group.
/// Categories created by the student go to "Others".
class SpendingGroup {
  final String key;
  final String _labelEn;
  final String _labelMs;
  final IconData icon;
  final Color color;
  const SpendingGroup(this.key, this._labelEn, this._labelMs, this.icon, this.color);

  /// Label in the app language.
  String get label => S.current.bm ? _labelMs : _labelEn;
}

const SpendingGroup groupFood =
    SpendingGroup('food', 'Food', 'Makanan', Icons.restaurant_outlined, AppColors.gold);
const SpendingGroup groupTransport =
    SpendingGroup('transport', 'Transport', 'Pengangkutan', Icons.directions_bus_outlined, AppColors.teal);
const SpendingGroup groupAcademic =
    SpendingGroup('academic', 'Academic', 'Akademik', Icons.school_outlined, AppColors.purple);
const SpendingGroup groupLiving =
    SpendingGroup('living', 'College & Living', 'Kolej & Kediaman', Icons.apartment_outlined, AppColors.orange);
const SpendingGroup groupEntertainment =
    SpendingGroup('entertainment', 'Entertainment', 'Hiburan', Icons.movie_outlined, Color(0xFFFF6B9A));
const SpendingGroup groupOthers =
    SpendingGroup('others', 'Others', 'Lain-lain', Icons.more_horiz, AppColors.gray500);

const List<SpendingGroup> spendingGroups = [
  groupFood,
  groupTransport,
  groupAcademic,
  groupLiving,
  groupEntertainment,
  groupOthers,
];

const Map<String, SpendingGroup> _groupByCategoryKey = {
  'campus_food': groupFood,
  'groceries': groupFood,
  'transportation': groupTransport,
  'travel_home': groupTransport,
  'tuition_fees': groupAcademic,
  'books_stationery': groupAcademic,
  'assignment_printing': groupAcademic,
  'academic_equipment': groupAcademic,
  'hostel_fees': groupLiving,
  'house_rental': groupLiving,
  'internet_data': groupLiving,
  'personal_care': groupLiving,
  'utilities': groupLiving,
  'entertainment': groupEntertainment,
  // healthcare, emergency, other_expense and custom categories -> Others
};

SpendingGroup spendingGroupFor(String? categoryKey) {
  if (categoryKey == null) return groupOthers;
  return _groupByCategoryKey[categoryKey] ?? groupOthers;
}

/// Expense categories already counted as fixed commitments in the
/// semester plan, so they are not deducted twice.
const Set<String> semesterCommitmentCategoryKeys = {'tuition_fees', 'hostel_fees'};

/// Maps a financial source key to the matching income category key.
String incomeCategoryKeyForSource(String sourceKey) {
  return sourceKey == 'other' ? 'other_income' : sourceKey;
}
