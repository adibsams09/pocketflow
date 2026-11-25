import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/student_profile.dart';

/// Reads and updates the signed-in student's row in `profiles`.
/// Row Level Security on the server makes sure a student can only
/// ever reach their own row.
class ProfileRepository {
  ProfileRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  static const _table = 'profiles';

  Future<StudentProfile?> fetchCurrentProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;

    final row = await _client.from(_table).select().eq('id', user.id).maybeSingle();
    return row == null ? null : StudentProfile.fromMap(row);
  }

  Future<StudentProfile> updateProfile(StudentProfile profile) async {
    final row = await _client
        .from(_table)
        .update(profile.toUpdateMap())
        .eq('id', profile.id)
        .select()
        .single();
    return StudentProfile.fromMap(row);
  }
}
