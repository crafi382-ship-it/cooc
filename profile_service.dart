import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../utils/app_error.dart';

class UserProfile {
  final String userId;
  final String? displayName;
  final String? avatarUrl;
  final String? bio;
  final bool isAdmin;
  final DateTime updatedAt;

  UserProfile({
    required this.userId,
    this.displayName,
    this.avatarUrl,
    this.bio,
    this.isAdmin = false,
    required this.updatedAt,
  });

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      userId: map['user_id'] as String,
      displayName: map['display_name'] as String?,
      avatarUrl: map['avatar_url'] as String?,
      bio: map['bio'] as String?,
      isAdmin: map['is_admin'] as bool? ?? false,
      updatedAt: DateTime.tryParse(
              map['updated_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class ProfileService {
  static final _client = Supabase.instance.client;
  static String get _uid => _client.auth.currentUser!.id;
  static String? get _email => _client.auth.currentUser?.email;

  static Future<UserProfile?> getCurrentProfile() async {
    try {
      final row = await _client
          .from('user_profiles')
          .select()
          .eq('user_id', _uid)
          .maybeSingle();

      if (row == null) return _createDefaultProfile();
      return UserProfile.fromMap(row as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  static Future<UserProfile?> _createDefaultProfile() async {
    try {
      final row = await _client
          .from('user_profiles')
          .upsert({
            'user_id': _uid,
            'display_name': _email?.split('@').first ?? 'User',
            'bio': null,
            'is_admin': false,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .select()
          .single();
      return UserProfile.fromMap(row as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  static Future<void> updateProfile({
    String? displayName,
    String? bio,
  }) async {
    try {
      final updates = <String, dynamic>{
        'updated_at': DateTime.now().toIso8601String(),
      };
      if (displayName != null) updates['display_name'] = displayName;
      if (bio != null) updates['bio'] = bio;

      await _client
          .from('user_profiles')
          .update(updates)
          .eq('user_id', _uid);
    } catch (e) {
      throw Exception(AppError.friendly(e));
    }
  }

  static Future<String?> uploadAvatar(File imageFile) async {
    try {
      final ext = p.extension(imageFile.path).toLowerCase();
      if (!['.jpg', '.jpeg', '.png', '.webp'].contains(ext)) {
        throw Exception('Please choose a JPEG or PNG image.');
      }

      final path = '$_uid/avatar$ext';
      await _client.storage.from('avatars').upload(
            path,
            imageFile,
            fileOptions: const FileOptions(upsert: true),
          );

      final url = _client.storage.from('avatars').getPublicUrl(path);

      await _client.from('user_profiles').update({
        'avatar_url': url,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('user_id', _uid);

      return url;
    } catch (e) {
      if (e is Exception &&
          e.toString().contains('Please choose')) rethrow;
      throw Exception(AppError.friendly(e));
    }
  }
}
