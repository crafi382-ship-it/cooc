import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/note_model.dart';

class LocalDb {
  static Database? _db;

  static Future<Database> get database async {
    _db ??= await _initDb();
    return _db!;
  }

  static Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'lu_notebook.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  static Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE notes (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        title TEXT NOT NULL,
        content TEXT NOT NULL,
        color TEXT DEFAULT "#FFFFFF",
        background_image_path TEXT,
        is_deleted INTEGER DEFAULT 0,
        deleted_at TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        is_synced INTEGER DEFAULT 0
      )
    ''');
    await db.execute(
        'CREATE INDEX idx_notes_user ON notes(user_id, is_deleted, updated_at)');
  }

  static Future<void> upsertNote(NoteModel note) async {
    final db = await database;
    await db.insert('notes', note.toLocalMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Future<void> upsertNotes(List<NoteModel> notes) async {
    final db = await database;
    final batch = db.batch();
    for (final note in notes) {
      batch.insert('notes', note.toLocalMap(),
          conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  static Future<List<NoteModel>> getActiveNotes(String userId) async {
    final db = await database;
    final rows = await db.query('notes',
        where: 'user_id = ? AND is_deleted = 0',
        whereArgs: [userId],
        orderBy: 'updated_at DESC');
    return rows.map(NoteModel.fromLocalMap).toList();
  }

  static Future<List<NoteModel>> getDeletedNotes(String userId) async {
    final db = await database;
    final rows = await db.query('notes',
        where: 'user_id = ? AND is_deleted = 1',
        whereArgs: [userId],
        orderBy: 'deleted_at DESC');
    return rows.map(NoteModel.fromLocalMap).toList();
  }

  static Future<List<NoteModel>> getUnsyncedNotes(String userId) async {
    final db = await database;
    final rows = await db.query('notes',
        where: 'user_id = ? AND is_synced = 0', whereArgs: [userId]);
    return rows.map(NoteModel.fromLocalMap).toList();
  }

  static Future<void> markSynced(String noteId) async {
    final db = await database;
    await db.update('notes', {'is_synced': 1},
        where: 'id = ?', whereArgs: [noteId]);
  }

  static Future<void> deleteNotePermanently(String noteId) async {
    final db = await database;
    await db.delete('notes', where: 'id = ?', whereArgs: [noteId]);
  }

  static Future<void> purgeOldTrash(String userId) async {
    final db = await database;
    final cutoff =
        DateTime.now().subtract(const Duration(days: 30)).toIso8601String();
    await db.delete('notes',
        where: 'user_id = ? AND is_deleted = 1 AND deleted_at < ?',
        whereArgs: [userId, cutoff]);
  }
}
