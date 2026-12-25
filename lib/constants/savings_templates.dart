import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';

/// Ready-made student savings goals.
class SavingsTemplate {
  final String key;
  final String _nameEn;
  final String _nameMs;
  final IconData icon;
  const SavingsTemplate(this.key, this._nameEn, this._nameMs, this.icon);

  /// Name in the app language.
  String get name => S.current.bm ? _nameMs : _nameEn;
}

const List<SavingsTemplate> savingsTemplates = [
  SavingsTemplate('new_laptop', 'New Laptop', 'Komputer Riba Baharu', Icons.laptop_outlined),
  SavingsTemplate('tuition_fees', 'Tuition Fees', 'Yuran Pengajian', Icons.school_outlined),
  SavingsTemplate('emergency_fund', 'Emergency Fund', 'Dana Kecemasan', Icons.health_and_safety_outlined),
  SavingsTemplate('fyp_expenses', 'Final Year Project Expenses', 'Perbelanjaan Projek Tahun Akhir', Icons.science_outlined),
  SavingsTemplate('graduation', 'Graduation Expenses', 'Perbelanjaan Konvokesyen', Icons.workspace_premium_outlined),
  SavingsTemplate('internship', 'Internship Expenses', 'Perbelanjaan Latihan Industri', Icons.badge_outlined),
  SavingsTemplate('travel', 'Travel Expenses', 'Perbelanjaan Melancong', Icons.flight_outlined),
  SavingsTemplate('new_smartphone', 'New Smartphone', 'Telefon Pintar Baharu', Icons.smartphone_outlined),
];

IconData savingsIconFor(String? templateKey) {
  for (final t in savingsTemplates) {
    if (t.key == templateKey) return t.icon;
  }
  return Icons.savings_outlined;
}
