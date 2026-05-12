import 'package:supabase_flutter/supabase_flutter.dart';

import '../utils/app_error.dart';

class GeminiKeyModel {
  final String id;
  final String name;
  final String keyValue;
  final bool isActive;
  final int priority;
  final DateTime createdAt;

  GeminiKeyModel({
    required this.id,
    required this.name,
    required this.keyValue,
    required this.isActive,
    required this.priority,
    required this.createdAt,
  });

  factory GeminiKeyModel.fromMap(Map<String, dynamic> map) {
    return GeminiKeyModel(
      id: map['id'] as String,
      name: map['name'] as String? ?? 'Unnamed Key',
      keyValue: map['key_value'] as String,
      isActive: map['is_active'] as bool? ?? true,
      priority: map['priority'] as int? ?? 0,
      createdAt:
          DateTime.tryParse(map['created_at'] as String? ?? '') ?? DateTime.now(),
    );
  }

  String get maskedKey {
    if (keyValue.length <= 8) return '••••••••';
    return '${keyValue.substring(0, 6)}••••${keyValue.substring(keyValue.length - 4)}';
  }
}

class AdminService {
  static final _client = Supabase.instance.client;

  static Future<bool> isCurrentUserAdmin() async {
    try {
      final uid = _client.auth.currentUser?.id;
      if (uid == null) return false;
      final result = await _client
          .from('user_profiles')
          .select('is_admin')
          .eq('user_id', uid)
          .maybeSingle();
      return result?['is_admin'] as bool? ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<List<GeminiKeyModel>> getAllKeys() async {
    try {
      final rows = await _client
          .from('gemini_keys')
          .select()
          .order('priority', ascending: true);
      return rows
          .map((r) => GeminiKeyModel.fromMap(r as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<List<String>> getActiveGeminiKeys() async {
    try {
      final rows = await _client
          .from('gemini_keys')
          .select('key_value')
          .eq('is_active', true)
          .order('priority', ascending: true);
      return rows.map((r) => r['key_value'] as String).toList();
    } catch (_) {
      return [];
    }
  }

  static Future<GeminiKeyModel> addKey({
    required String name,
    required String keyValue,
    int priority = 0,
  }) async {
    try {
      final uid = _client.auth.currentUser?.id;
      if (uid == null) throw Exception('You must be logged in to do this.');
      final row = await _client
          .from('gemini_keys')
          .insert({
            'name': name,
            'key_value': keyValue,
            'is_active': true,
            'priority': priority,
            'created_by': uid,
          })
          .select()
          .single();
      return GeminiKeyModel.fromMap(row as Map<String, dynamic>);
    } catch (e) {
      if (e is Exception && e.toString().contains('You must be logged in')) rethrow;
      throw Exception(AppError.friendly(e));
    }
  }

  static Future<void> updateKey(
    String id, {
    String? name,
    String? keyValue,
    bool? isActive,
    int? priority,
  }) async {
    try {
      final updates = <String, dynamic>{};
      if (name != null) updates['name'] = name;
      if (keyValue != null) updates['key_value'] = keyValue;
      if (isActive != null) updates['is_active'] = isActive;
      if (priority != null) updates['priority'] = priority;
      if (updates.isEmpty) return;
      await _client.from('gemini_keys').update(updates).eq('id', id);
    } catch (e) {
      throw Exception(AppError.friendly(e));
    }
  }

  static Future<void> deleteKey(String id) async {
    try {
      await _client.from('gemini_keys').delete().eq('id', id);
    } catch (e) {
      throw Exception(AppError.friendly(e));
    }
  }

  static Future<void> toggleKey(String id, bool isActive) async {
    try {
      await _client
          .from('gemini_keys')
          .update({'is_active': isActive})
          .eq('id', id);
    } catch (e) {
      throw Exception(AppError.friendly(e));
    }
  }
}
