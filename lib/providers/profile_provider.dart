import 'package:flutter/foundation.dart';

import '../l10n/app_strings.dart';
import '../models/student_profile.dart';
import '../repositories/profile_repository.dart';
import '../utils/error_messages.dart';

/// Holds the signed-in student's profile for every screen that needs it
/// (Home greeting, Profile tab, Edit Profile).
class ProfileProvider extends ChangeNotifier {
  ProfileProvider({ProfileRepository? repository})
      : _repository = repository ?? ProfileRepository();

  final ProfileRepository _repository;

  StudentProfile? _profile;
  bool _isLoading = false;
  String? _error;
  String? _loadedUserId;

  StudentProfile? get profile => _profile;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Loads the profile once per signed-in user.
  Future<void> loadFor(String userId) async {
    if (_loadedUserId == userId && (_profile != null || _isLoading)) return;
    _loadedUserId = userId;
    await refresh();
  }

  Future<void> refresh() async {
    final requestedFor = _loadedUserId;
    _isLoading = true;
    _error = null;
    notifyListeners();

    StudentProfile? result;
    String? error;
    try {
      result = await _repository.fetchCurrentProfile();
      if (result == null) error = S.current.profileNotFound;
    } catch (e) {
      error = friendlyErrorMessage(e);
    }

    // The user may have logged out while the request was running.
    if (requestedFor != _loadedUserId) return;

    _profile = result;
    _error = error;
    _isLoading = false;
    notifyListeners();
  }

  /// Saves the chosen cat avatar (null = initials). Throws on failure.
  Future<void> setAvatar(String? key) async {
    final current = _profile;
    if (current == null) return;
    await _repository.setAvatar(key);
    _profile = current.withAvatar(key);
    notifyListeners();
  }

  /// Saves changes. Throws so the screen can show the error message.
  Future<void> save(StudentProfile updated) async {
    _profile = await _repository.updateProfile(updated);
    notifyListeners();
  }

  /// Called on logout so the next user never sees old data.
  void clear() {
    _profile = null;
    _error = null;
    _isLoading = false;
    _loadedUserId = null;
    notifyListeners();
  }
}
