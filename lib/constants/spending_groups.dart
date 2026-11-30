import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Student spending groups used by Spending Insights.
/// Each system expense category (by its `key`) belongs to one group.
/// Categories created by the student go to "Others".
class SpendingGroup {
  final String key;
  final String label;
  final IconData icon;
  final Color color;
  const SpendingGroup(this.key, this.label, this.icon, this.color);
}

const SpendingGroup groupFood =
    SpendingGroup('food', 'Food', Icons.restaurant_outlined, Color(0xFF126C51));
const SpendingGroup groupTransport =
    SpendingGroup('transport', 'Transport', Icons.directions_bus_outlined, Color(0xFF2FA678));
const SpendingGroup groupAcademic =
    SpendingGroup('academic', 'Academic', Icons.school_outlined, Color(0xFF8BC34A));
const SpendingGroup groupLiving =
    SpendingGroup('living', 'College & Living', Icons.apartment_outlined, Color(0xFFDE9C3B));
const SpendingGroup groupEntertainment =
    SpendingGroup('entertainment', 'Entertainment', Icons.movie_outlined, Color(0xFFD14F4C));
const SpendingGroup groupOthers =
    SpendingGroup('others', 'Others', Icons.more_horiz, AppColors.gray500);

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
