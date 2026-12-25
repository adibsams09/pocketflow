import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget_flutter/models/student_profile.dart';
import 'package:mybudget_flutter/widgets/cat_avatar.dart';
import 'package:mybudget_flutter/widgets/profile_avatar.dart';

// 24/12/2026: profile avatars are six cat breeds drawn in code.

const _profile = StudentProfile(
  id: 'u1',
  fullName: 'Adib Syafiq',
  email: 'adib@example.com',
  university: 'UPSI',
  programme: 'Pendidikan IT',
  yearOfStudy: 3,
  currentSemester: 6,
  mainFinancialSource: 'ptptn',
);

void main() {
  test('six breeds with keys that match the database check', () {
    expect(CatBreed.values.map((b) => b.key).toList(), [
      'calico',
      'siamese',
      'tabby',
      'oyen',
      'british_shorthair',
      'maine_coon',
    ]);
    for (final b in CatBreed.values) {
      expect(CatBreed.fromKey(b.key), b);
    }
    expect(CatBreed.fromKey(null), isNull);
    expect(CatBreed.fromKey('dog'), isNull);
  });

  test('avatar key is read from the profile row and can be changed', () {
    final row = {
      'id': 'u1',
      'full_name': 'Adib Syafiq',
      'email': 'adib@example.com',
      'avatar_key': 'oyen',
    };
    final p = StudentProfile.fromMap(row);
    expect(p.avatarKey, 'oyen');
    expect(p.withAvatar(null).avatarKey, isNull);
    expect(p.withAvatar('tabby').fullName, 'Adib Syafiq');
    // Old rows (before migration 0010) have no avatar_key: initials.
    row.remove('avatar_key');
    expect(StudentProfile.fromMap(row).avatarKey, isNull);
  });

  testWidgets('no avatar shows the initials', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: Center(child: ProfileAvatar(profile: _profile, size: 52))),
    ));
    expect(find.text('AS'), findsOneWidget);
    expect(find.byType(CatAvatar), findsNothing);
  });

  testWidgets('every cat draws at the requested size', (tester) async {
    for (final b in CatBreed.values) {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Center(child: ProfileAvatar(profile: _profile.withAvatar(b.key), size: 64)),
        ),
      ));
      expect(find.byType(CatAvatar), findsOneWidget);
      expect(tester.getSize(find.byType(CatAvatar)), const Size(64, 64));
      expect(tester.takeException(), isNull);
    }
  });
}
