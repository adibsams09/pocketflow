import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/student_profile.dart';
import '../repositories/profile_photo_repository.dart';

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

  /// True while [resetPasswordWithCode] runs. Checking the emailed code
  /// signs the user in for a moment; AuthGate must not open the app then.
  static bool recoveringPassword = false;

  /// Verifies the emailed code and sets the new password, then signs out
  /// everywhere so the student logs in again with the new password.
  Future<void> resetPasswordWithCode({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    recoveringPassword = true;
    try {
      // This creates a short session (needed to change the password).
      await _auth.verifyOTP(
        type: OtpType.recovery,
        email: email.trim(),
        token: code.trim(),
      );
      try {
        await _auth.updateUser(UserAttributes(password: newPassword));
      } finally {
        // Also when saving failed: never leave the student signed in from a
        // reset code. Other phones are signed out too (the password changed).
        await _signOutAfterRecovery();
      }
    } finally {
      recoveringPassword = false;
    }
  }

  Future<void> _signOutAfterRecovery() async {
    try {
      await _auth.signOut(scope: SignOutScope.global);
    } catch (_) {
      await _auth.signOut(scope: SignOutScope.local); // at least on this phone
    }
  }

  /// Checks the signed-in student's password by signing in again. Used
  /// before sensitive actions (change password, delete account).
  Future<void> confirmCurrentPassword(String password) async {
    final email = currentUser?.email;
    if (email == null) throw const AuthException('Not signed in');
    await _auth.signInWithPassword(email: email, password: password);
  }

  /// Changes the password of the signed-in student after confirming the
  /// current one.
  Future<void> changePassword({required String currentPassword, required String newPassword}) async {
    await confirmCurrentPassword(currentPassword);
    await _auth.updateUser(UserAttributes(password: newPassword));
  }

  /// Permanently deletes the signed-in student's account and all their data
  /// (database function `delete_my_account`, migration 0009), then signs
  /// out on this phone. The password is confirmed first.
  Future<void> deleteAccount({required String password}) async {
    await confirmCurrentPassword(password);
    // Files are not part of the database, so the photo is deleted first.
    await ProfilePhotoRepository(client: _client).deleteAllFiles();
    await _client.rpc('delete_my_account');
    // The account no longer exists, so only the local session is cleared.
    await _auth.signOut(scope: SignOutScope.local);
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }
}
