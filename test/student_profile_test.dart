import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget_flutter/models/student_profile.dart';

void main() {
  final row = <String, dynamic>{
    'id': '11111111-1111-1111-1111-111111111111',
    'full_name': 'Nur Aisyah binti Ahmad',
    'email': 'aisyah@siswa.upsi.edu.my',
    'university': 'Universiti Pendidikan Sultan Idris (UPSI)',
    'programme': 'Bachelor of Education (IT)',
    'year_of_study': 3,
    'current_semester': 5,
    'main_financial_source': 'ptptn',
    'created_at': '2026-11-25T13:00:00Z',
  };

  test('fromMap reads a profiles row', () {
    final p = StudentProfile.fromMap(row);
    expect(p.fullName, 'Nur Aisyah binti Ahmad');
    expect(p.yearOfStudy, 3);
    expect(p.currentSemester, 5);
    expect(p.mainFinancialSource, 'ptptn');
    expect(p.isAcademicInfoComplete, isTrue);
  });

  test('toUpdateMap only contains editable columns', () {
    final map = StudentProfile.fromMap(row).toUpdateMap();
    expect(map.keys, containsAll(<String>[
      'full_name', 'university', 'programme',
      'year_of_study', 'current_semester', 'main_financial_source',
    ]));
    expect(map.containsKey('id'), isFalse);
    expect(map.containsKey('email'), isFalse);
  });

  test('firstName and initials', () {
    final p = StudentProfile.fromMap(row);
    expect(p.firstName, 'Nur');
    expect(p.initials, 'NA');
    expect(p.copyWith(fullName: 'Ali').initials, 'A');
    expect(p.copyWith(fullName: '  ').initials, '?');
    expect(p.copyWith(fullName: '').firstName, 'Student');
  });

  test('placeholder values mean the profile is incomplete', () {
    final p = StudentProfile.fromMap({...row, 'university': 'Not set'});
    expect(p.isAcademicInfoComplete, isFalse);
  });
}
