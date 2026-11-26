import 'package:flutter/material.dart';

/// Ready-made student savings goals.
class SavingsTemplate {
  final String key;
  final String name;
  final IconData icon;
  const SavingsTemplate(this.key, this.name, this.icon);
}

const List<SavingsTemplate> savingsTemplates = [
  SavingsTemplate('new_laptop', 'New Laptop', Icons.laptop_outlined),
  SavingsTemplate('tuition_fees', 'Tuition Fees', Icons.school_outlined),
  SavingsTemplate('emergency_fund', 'Emergency Fund', Icons.health_and_safety_outlined),
  SavingsTemplate('fyp_expenses', 'Final Year Project Expenses', Icons.science_outlined),
  SavingsTemplate('graduation', 'Graduation Expenses', Icons.workspace_premium_outlined),
  SavingsTemplate('internship', 'Internship Expenses', Icons.badge_outlined),
  SavingsTemplate('travel', 'Travel Expenses', Icons.flight_outlined),
  SavingsTemplate('new_smartphone', 'New Smartphone', Icons.smartphone_outlined),
];

IconData savingsIconFor(String? templateKey) {
  for (final t in savingsTemplates) {
    if (t.key == templateKey) return t.icon;
  }
  return Icons.savings_outlined;
}
