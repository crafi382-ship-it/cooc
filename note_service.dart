import 'package:supabase_flutter/supabase_flutter.dart';

import '../database/local_db.dart';
import '../models/note_model.dart';
import '../utils/app_error.dart';

class NoteService {
  final SupabaseClient _client = Supabase.instance.client;
  String get _uid => _client.auth.currentUser!.id;

  Future<List<NoteModel>> getActiveNotes() async {
    try {
      return await LocalDb.getActiveNotes(_uid);
    } catch (_) {
      return [];
    }
  }

  Future<List<NoteModel>> getDeletedNotes() async {
    try {
      return await LocalDb.getDeletedNotes(_uid);
    } catch (_) {
      return [];
    }
  }

  Future<NoteModel> createNote({
    required String title,
    required String content,
    String color = '#FFFFFF',
    String? backgroundImagePath,
  }) async {
    try {
      final note = NoteModel.create(
        userId: _uid,
        title: title,
        content: content,
        color: color,
        backgroundImagePath: backgroundImagePath,
      );
      await LocalDb.upsertNote(note);
      return note;
    } catch (e) {
      throw Exception(AppError.friendly(e));
    }
  }

  Future<NoteModel> updateNote(NoteModel note) async {
    try {
      final updated = note.copyWith(isSynced: false);
      await LocalDb.upsertNote(updated);
      return updated;
    } catch (e) {
      throw Exception(AppError.friendly(e));
    }
  }

  Future<void> softDeleteNote(NoteModel note) async {
    try {
      final deleted = note.copyWith(
        isDeleted: true,
        deletedAt: DateTime.now(),
        isSynced: false,
      );
      await LocalDb.upsertNote(deleted);
    } catch (e) {
      throw Exception(AppError.friendly(e));
    }
  }

  Future<void> restoreNote(NoteModel note) async {
    try {
      final restored = note.copyWith(isDeleted: false, isSynced: false);
      await LocalDb.upsertNote(restored);
    } catch (e) {
      throw Exception(AppError.friendly(e));
    }
  }

  Future<void> permanentlyDeleteNote(NoteModel note) async {
    try {
      await LocalDb.deleteNotePermanently(note.id);
    } catch (_) {}
    try {
      await _client.from('notes').delete().eq('id', note.id);
    } catch (_) {}
  }

  Future<void> purgeOldTrash() async {
    try {
      await LocalDb.purgeOldTrash(_uid);
    } catch (_) {}
  }

  Future<void> pushUnsynced() async {
    try {
      final unsynced = await LocalDb.getUnsyncedNotes(_uid);
      if (unsynced.isEmpty) return;
      final maps = unsynced.map((n) => n.toSupabaseMap()).toList();
      await _client.from('notes').upsert(maps);
      for (final note in unsynced) {
        await LocalDb.markSynced(note.id);
      }
    } catch (_) {}
  }

  Future<void> pullFromCloud() async {
    try {
      final rows = await _client
          .from('notes')
          .select()
          .eq('user_id', _uid)
          .order('updated_at', ascending: false);
      final notes = rows
          .map((r) => NoteModel.fromSupabaseMap(r as Map<String, dynamic>))
          .toList();
      await LocalDb.upsertNotes(notes);
    } catch (_) {}
  }

  Future<void> fullSync() async {
    await pushUnsynced();
    await pullFromCloud();
    await purgeOldTrash();
  }
}
