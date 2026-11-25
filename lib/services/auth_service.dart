import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/student_profile.dart';

/// All Supabase Authentication calls live here so screens never talk to
/// Supabase directly.
class AuthService {
  AuthService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  GoTrueClient get _auth => _client.auth;

  Session? get currentSession => _auth.currentSession;
  User? get currentUser => _auth.currentUser;

  /// Emits whenever the user signs in, signs out or the session refreshes.
  Stream<AuthState> get authStateChanges => _auth.onAuthStateChange;

  Future<void> signIn({required String email, required String password}) async {
    await _auth.signInWithPassword(email: email.trim(), password: password);
  }

  /// Registers a student. The academic details are sent as metadata and a
  /// database trigger saves them to `profiles`.
  ///
  /// Returns `true` when the student is signed in straight away, or `false`
  /// when Supabase requires email verification first.
  Future<bool> registerStudent({
    required String email,
    required String password,
    required String fullName,
    required String university,
    required String programme,
    required int yearOfStudy,
    required int currentSemester,
    required String mainFinancialSource,
  }) async {
    final response = await _auth.signUp(
      email: email.trim(),
      password: password,
      data: StudentProfile.signUpMetadata(
        fullName: fullName,
        university: university,
        programme: programme,
        yearOfStudy: yearOfStudy,
        currentSemester: currentSemester,
        mainFinancialSource: mainFinancialSource,
      ),
    );

    // When email confirmation is on, Supabase does not return an error for
    // an email that is already registered; it returns a user with no
    // identities instead.
    final identities = response.user?.identities;
    if (response.session == null && identities != null && identities.isEmpty) {
      throw const AuthException('User already registered');
    }

    return response.session != null;
  }

  /// Sends a password reset email. The email template must include the
  /// {{ .Token }} code (see docs/SUPABASE_SETUP.md).
  Future<void> sendPasswordResetCode(String email) async {
    await _auth.resetPasswordForEmail(email.trim());
  }

  /// Verifies the emailed code (this signs the user in) and sets the new
  /// password.
  Future<void> resetPasswordWithCode({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    await _auth.verifyOTP(
      type: OtpType.recovery,
      email: email.trim(),
      token: code.trim(),
    );
    await _auth.updateUser(UserAttributes(password: newPassword));
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }
}
