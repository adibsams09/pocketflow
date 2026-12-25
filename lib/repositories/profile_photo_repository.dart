import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

/// The student's own profile photo in the private bucket `profile-photos`
/// (migration 0011). Storage policies only let students reach the folder
/// named with their own user id.
class ProfilePhotoRepository {
  ProfilePhotoRepository({SupabaseClient? client}) : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  static const bucket = 'profile-photos';

  StorageFileApi get _files => _client.storage.from(bucket);

  Future<Uint8List> download(String path) => _files.download(path);

  /// Uploads [png] and links it to the profile. Returns its path.
  Future<String> save(Uint8List png) async {
    final userId = _client.auth.currentUser!.id;
    // A new name each time, so an old copy is never shown by mistake.
    final path = '$userId/${DateTime.now().millisecondsSinceEpoch}.png';
    await _files.uploadBinary(path, png, fileOptions: const FileOptions(contentType: 'image/png'));
    try {
      await _client.from('profiles').update({'photo_path': path}).eq('id', userId);
    } catch (_) {
      await _tryRemoveAll(only: path); // do not leave an unused file behind
      rethrow;
    }
    await _tryRemoveAll(except: path);
    return path;
  }

  /// Unlinks the photo from the profile and deletes the file.
  Future<void> remove() async {
    final userId = _client.auth.currentUser!.id;
    await _client.from('profiles').update({'photo_path': null}).eq('id', userId);
    await _tryRemoveAll();
  }

  /// Deletes every photo of the signed-in student. Used before the account is
  /// deleted, so it throws when a photo could not be deleted.
  Future<void> deleteAllFiles({String? except}) async {
    final userId = _client.auth.currentUser!.id;
    final List<FileObject> files;
    try {
      files = await _files.list(path: userId);
    } on StorageException catch (e) {
      // Migration 0011 not run yet: there are no photos to delete.
      if (e.message.toLowerCase().contains('bucket not found')) return;
      rethrow;
    }
    final paths = [for (final f in files) '$userId/${f.name}']..remove(except);
    if (paths.isNotEmpty) await _files.remove(paths);
  }

  /// Clean-up that must not fail the student's action. Leftovers are deleted
  /// the next time the photo changes, or with the account.
  Future<void> _tryRemoveAll({String? only, String? except}) async {
    try {
      if (only != null) {
        await _files.remove([only]);
      } else {
        await deleteAllFiles(except: except);
      }
    } catch (_) {
      // Ignored on purpose, see above.
    }
  }
}
