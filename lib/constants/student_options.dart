import 'package:flutter/material.dart';

/// A student's main source of money. The `key` values match the
/// `main_financial_source` check constraint in the database.
class FinancialSource {
  final String key;
  final String label;
  final IconData icon;
  const FinancialSource(this.key, this.label, this.icon);
}

const List<FinancialSource> financialSources = [
  FinancialSource('ptptn', 'PTPTN', Icons.account_balance_outlined),
  FinancialSource('scholarship', 'Scholarship', Icons.school_outlined),
  FinancialSource('family_allowance', 'Family Allowance', Icons.family_restroom_outlined),
  FinancialSource('part_time_job', 'Part-Time Job', Icons.work_outline),
  FinancialSource('internship_allowance', 'Internship Allowance', Icons.badge_outlined),
  FinancialSource('financial_aid', 'Financial Aid', Icons.volunteer_activism_outlined),
  FinancialSource('personal_savings', 'Personal Savings', Icons.savings_outlined),
  FinancialSource('other', 'Other', Icons.more_horiz),
];

FinancialSource financialSourceFor(String key) {
  return financialSources.firstWhere(
    (s) => s.key == key,
    orElse: () => financialSources.last,
  );
}

/// Years of study offered in the form (the database accepts 1–7).
const List<int> yearsOfStudy = [1, 2, 3, 4, 5, 6];

/// Semesters offered in the form (the database accepts 1–14).
/// 12 covers long programmes and trimester systems.
const List<int> semesters = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12];

/// Suggestions for the university field. Students can still type any
/// university that is not listed, so registration is not limited to these.
const List<String> malaysianUniversities = [
  // Public universities
  'Universiti Malaya (UM)',
  'Universiti Sains Malaysia (USM)',
  'Universiti Kebangsaan Malaysia (UKM)',
  'Universiti Putra Malaysia (UPM)',
  'Universiti Teknologi Malaysia (UTM)',
  'Universiti Teknologi MARA (UiTM)',
  'Universiti Islam Antarabangsa Malaysia (UIAM)',
  'Universiti Utara Malaysia (UUM)',
  'Universiti Malaysia Sarawak (UNIMAS)',
  'Universiti Malaysia Sabah (UMS)',
  'Universiti Pendidikan Sultan Idris (UPSI)',
  'Universiti Sains Islam Malaysia (USIM)',
  'Universiti Malaysia Terengganu (UMT)',
  'Universiti Tun Hussein Onn Malaysia (UTHM)',
  'Universiti Teknikal Malaysia Melaka (UTeM)',
  'Universiti Malaysia Perlis (UniMAP)',
  'Universiti Malaysia Pahang Al-Sultan Abdullah (UMPSA)',
  'Universiti Sultan Zainal Abidin (UniSZA)',
  'Universiti Malaysia Kelantan (UMK)',
  'Universiti Pertahanan Nasional Malaysia (UPNM)',
  // Private universities
  'Multimedia University (MMU)',
  'Universiti Teknologi PETRONAS (UTP)',
  'Universiti Tenaga Nasional (UNITEN)',
  'Universiti Tunku Abdul Rahman (UTAR)',
  'Universiti Kuala Lumpur (UniKL)',
  'Universiti Selangor (UNISEL)',
  'Management and Science University (MSU)',
  'Asia Pacific University (APU)',
  'Taylor\'s University',
  'Sunway University',
  'UCSI University',
  'INTI International University',
  'SEGi University',
  'Monash University Malaysia',
  'University of Nottingham Malaysia',
  'Heriot-Watt University Malaysia',
  'Xiamen University Malaysia',
];
