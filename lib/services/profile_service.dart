import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:aha/app_state.dart';

/// Loads and updates the logged-in customer's row in the "Users" table,
/// including the profile photo stored in the public "avatars" bucket.
class ProfileService {
  static SupabaseClient get _db => Supabase.instance.client;

  static Future<Map<String, dynamic>?> load() async {
    final user = _db.auth.currentUser;
    if (user == null) return null;
    final data = await _db.from('Users').select().eq('id', user.id).maybeSingle();
    final profile = <String, dynamic>{'email': user.email, ...?data};
    AppState.profile.value = profile;
    return profile;
  }

  /// Uploads [photo] to avatars/<user id>/... and saves its URL on the profile.
  static Future<String> uploadAvatar(XFile photo) async {
    final user = _db.auth.currentUser!;
    final bytes = await photo.readAsBytes();
    final name = photo.name.toLowerCase();
    final ext = name.endsWith('.png') ? 'png' : name.endsWith('.webp') ? 'webp' : 'jpg';
    final contentType = ext == 'jpg' ? 'image/jpeg' : 'image/$ext';
    // A new file name each time, so phones don't keep showing a cached old photo.
    final path = '${user.id}/avatar_${DateTime.now().millisecondsSinceEpoch}.$ext';

    final storage = _db.storage.from('avatars');
    await storage.uploadBinary(path, bytes, fileOptions: FileOptions(contentType: contentType, upsert: true));
    final url = storage.getPublicUrl(path);

    await _db.from('Users').update({'avatar_url': url}).eq('id', user.id);

    // Remove older photos of this user (best effort).
    try {
      final old = await storage.list(path: user.id);
      final stale = old.map((f) => '${user.id}/${f.name}').where((p) => p != path).toList();
      if (stale.isNotEmpty) await storage.remove(stale);
    } catch (_) {}

    AppState.profile.value = {...?AppState.profile.value, 'avatar_url': url};
    return url;
  }

  static Future<void> removeAvatar() async {
    final user = _db.auth.currentUser!;
    try {
      final files = await _db.storage.from('avatars').list(path: user.id);
      if (files.isNotEmpty) {
        await _db.storage.from('avatars').remove(files.map((f) => '${user.id}/${f.name}').toList());
      }
    } catch (_) {}
    await _db.from('Users').update({'avatar_url': null}).eq('id', user.id);
    AppState.profile.value = {...?AppState.profile.value, 'avatar_url': null};
  }
}
