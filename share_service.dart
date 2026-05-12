import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../models/note_model.dart';
import '../utils/app_error.dart';

const _uuid = Uuid();

class SharedNote {
  final String id;
  final String noteId;
  final String sharedBy;
  final String shareToken;
  final String? sharedWithEmail;
  final bool canEdit;
  final DateTime createdAt;
  final String? noteTitle;
  final String? noteContent;

  SharedNote({
    required this.id,
    required this.noteId,
    required this.sharedBy,
    required this.shareToken,
    this.sharedWithEmail,
    required this.canEdit,
    required this.createdAt,
    this.noteTitle,
    this.noteContent,
  });

  factory SharedNote.fromMap(Map<String, dynamic> map) {
    return SharedNote(
      id: map['id'] as String,
      noteId: map['note_id'] as String,
      sharedBy: map['shared_by'] as String,
      shareToken: map['share_token'] as String,
      sharedWithEmail: map['shared_with_email'] as String?,
      canEdit: map['can_edit'] as bool? ?? false,
      createdAt:
          DateTime.tryParse(map['created_at'] as String? ?? '') ?? DateTime.now(),
      noteTitle: map['title'] as String?,
      noteContent: map['content'] as String?,
    );
  }
}

class ShareService {
  static final _client = Supabase.instance.client;
  static String get _uid => _client.auth.currentUser!.id;

  static Future<SharedNote> shareNote(
    NoteModel note, {
    String? sharedWithEmail,
    bool canEdit = false,
  }) async {
    try {
      final token = _uuid.v4().replaceAll('-', '').substring(0, 16);
      final row = await _client
          .from('shared_notes')
          .insert({
            'note_id': note.id,
            'shared_by': _uid,
            'share_token': token,
            'shared_with_email':
                (sharedWithEmail?.isEmpty ?? true) ? null : sharedWithEmail,
            'can_edit': canEdit,
            'title': note.title,
            'content': note.content,
          })
          .select()
          .single();
      return SharedNote.fromMap(row as Map<String, dynamic>);
    } catch (e) {
      throw Exception(AppError.friendly(e));
    }
  }

  static Future<List<SharedNote>> getMySharedNotes() async {
    try {
      final rows = await _client
          .from('shared_notes')
          .select()
          .eq('shared_by', _uid)
          .order('created_at', ascending: false);
      return rows
          .map((r) => SharedNote.fromMap(r as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<SharedNote?> getSharedNote(String token) async {
    try {
      final trimmed = token.trim();
      if (trimmed.isEmpty) return null;
      final row = await _client
          .from('shared_notes')
          .select()
          .eq('share_token', trimmed)
          .maybeSingle();
      if (row == null) return null;
      return SharedNote.fromMap(row as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  static Future<void> revokeShare(String shareId) async {
    try {
      await _client.from('shared_notes').delete().eq('id', shareId);
    } catch (e) {
      throw Exception(AppError.friendly(e));
    }
  }

  static Future<void> updateSharedSnapshot(
      String noteId, String title, String content) async {
    try {
      await _client.from('shared_notes').update({
        'title': title,
        'content': content,
      }).eq('note_id', noteId).eq('shared_by', _uid);
    } catch (_) {}
  }
}
