import '../l10n/app_strings.dart';

/// A student's academic profile, stored in the `profiles` table.
class StudentProfile {
  /// Placeholder written by the database when sign-up metadata is missing.
  static const notSet = 'Not set';

  final String id;
  final String fullName;
  final String email;
  final String university;
  final String programme;
  final int yearOfStudy;
  final int currentSemester;
  final String mainFinancialSource;

  /// Chosen cat avatar (migration 0010), or null to show the initials.
  final String? avatarKey;

  /// Where the student's own photo is stored (migration 0011), or null.
  /// The photo is shown instead of the cat.
  final String? photoPath;

  const StudentProfile({
    required this.id,
    required this.fullName,
    required this.email,
    required this.university,
    required this.programme,
    required this.yearOfStudy,
    required this.currentSemester,
    required this.mainFinancialSource,
    this.avatarKey,
    this.photoPath,
  });

  factory StudentProfile.fromMap(Map<String, dynamic> map) {
    return StudentProfile(
      id: map['id'] as String,
      fullName: (map['full_name'] as String?) ?? '',
      email: (map['email'] as String?) ?? '',
      university: (map['university'] as String?) ?? notSet,
      programme: (map['programme'] as String?) ?? notSet,
      yearOfStudy: (map['year_of_study'] as num?)?.toInt() ?? 1,
      currentSemester: (map['current_semester'] as num?)?.toInt() ?? 1,
      mainFinancialSource: (map['main_financial_source'] as String?) ?? 'other',
      avatarKey: map['avatar_key'] as String?,
      photoPath: map['photo_path'] as String?,
    );
  }

  /// The same profile with a different avatar (null = initials).
  StudentProfile withAvatar(String? key) => _copy(key, photoPath);

  /// The same profile with another photo (null = none).
  StudentProfile withPhoto(String? path) => _copy(avatarKey, path);

  StudentProfile _copy(String? avatarKey, String? photoPath) => StudentProfile(
        id: id,
        fullName: fullName,
        email: email,
        university: university,
        programme: programme,
        yearOfStudy: yearOfStudy,
        currentSemester: currentSemester,
        mainFinancialSource: mainFinancialSource,
        avatarKey: avatarKey,
        photoPath: photoPath,
      );

  /// Columns the student is allowed to change (matches the DB grant).
  Map<String, dynamic> toUpdateMap() {
    return {
      'full_name': fullName.trim(),
      'university': university.trim(),
      'programme': programme.trim(),
      'year_of_study': yearOfStudy,
      'current_semester': currentSemester,
      'main_financial_source': mainFinancialSource,
    };
  }

  /// Data sent with sign-up. A database trigger copies it into `profiles`.
  static Map<String, dynamic> signUpMetadata({
    required String fullName,
    required String university,
    required String programme,
    required int yearOfStudy,
    required int currentSemester,
    required String mainFinancialSource,
  }) {
    return {
      'full_name': fullName.trim(),
      'university': university.trim(),
      'programme': programme.trim(),
      'year_of_study': yearOfStudy,
      'current_semester': currentSemester,
      'main_financial_source': mainFinancialSource,
    };
  }

  StudentProfile copyWith({
    String? fullName,
    String? university,
    String? programme,
    int? yearOfStudy,
    int? currentSemester,
    String? mainFinancialSource,
  }) {
    return StudentProfile(
      id: id,
      email: email,
      fullName: fullName ?? this.fullName,
      university: university ?? this.university,
      programme: programme ?? this.programme,
      yearOfStudy: yearOfStudy ?? this.yearOfStudy,
      currentSemester: currentSemester ?? this.currentSemester,
      mainFinancialSource: mainFinancialSource ?? this.mainFinancialSource,
    );
  }

  String get firstName {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    return parts.isEmpty || parts.first.isEmpty ? S.current.studentFallbackName : parts.first;
  }

  /// Up to two initials for the avatar, e.g. "Ali Ahmad" -> "AA".
  String get initials {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  /// False when the profile was created without academic details.
  bool get isAcademicInfoComplete =>
      university != notSet && programme != notSet;
}
