import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../app_theme.dart';
import '../models/note_model.dart';
import '../services/note_service.dart';

class TrashScreen extends StatefulWidget {
  const TrashScreen({super.key});

  @override
  State<TrashScreen> createState() => _TrashScreenState();
}

class _TrashScreenState extends State<TrashScreen> {
  final _noteService = NoteService();
  List<NoteModel> _notes = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final notes = await _noteService.getDeletedNotes();
    if (mounted) setState(() { _notes = notes; _isLoading = false; });
  }

  Future<void> _restore(NoteModel note) async {
    await _noteService.restoreNote(note);
    await _load();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Note restored!', style: GoogleFonts.poppins(fontSize: 13)),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
      ));
    }
  }

  Future<void> _deletePermanently(NoteModel note) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Delete Permanently?',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
        content: Text(
          'This note will be deleted forever and cannot be recovered.',
          style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: GoogleFonts.poppins(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red, minimumSize: const Size(80, 40)),
            child: Text('Delete Forever', style: GoogleFonts.poppins()),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await _noteService.permanentlyDeleteNote(note);
      await _load();
    }
  }

  Future<void> _emptyTrash() async {
    if (_notes.isEmpty) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Empty Trash?',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
        content: Text(
          'All ${_notes.length} note${_notes.length == 1 ? '' : 's'} will be permanently deleted.',
          style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: GoogleFonts.poppins(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red, minimumSize: const Size(80, 40)),
            child: Text('Empty Trash', style: GoogleFonts.poppins()),
          ),
        ],
      ),
    );
    if (confirm == true) {
      for (final n in _notes) {
        await _noteService.permanentlyDeleteNote(n);
      }
      await _load();
    }
  }

  int _daysLeft(NoteModel note) {
    if (note.deletedAt == null) return 30;
    final elapsed = DateTime.now().difference(note.deletedAt!).inDays;
    return (30 - elapsed).clamp(0, 30);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_ios_rounded),
        ),
        title: Text('Trash', style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
        actions: [
          if (_notes.isNotEmpty)
            TextButton(
              onPressed: _emptyTrash,
              child: Text('Empty',
                  style: GoogleFonts.poppins(
                      color: Colors.red, fontWeight: FontWeight.w600)),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.accentColor))
          : _notes.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.delete_outline_rounded,
                          size: 64, color: Colors.grey.withValues(alpha: 0.4)),
                      const SizedBox(height: 16),
                      Text('Trash is empty',
                          style: GoogleFonts.poppins(
                              fontSize: 16,
                              color: Colors.grey,
                              fontWeight: FontWeight.w500)),
                    ],
                  ),
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline_rounded,
                              size: 15, color: Colors.grey.shade500),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Notes are permanently deleted after 30 days in trash.',
                              style: GoogleFonts.poppins(
                                  fontSize: 12, color: Colors.grey.shade500),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                        itemCount: _notes.length,
                        itemBuilder: (ctx, i) {
                          final note = _notes[i];
                          final days = _daysLeft(note);
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              color: isDark ? AppTheme.cardDark : Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                  color: Colors.grey.withValues(alpha: 0.15)),
                            ),
                            child: ListTile(
                              contentPadding:
                                  const EdgeInsets.fromLTRB(16, 8, 8, 8),
                              title: Text(
                                note.title.isEmpty ? 'Untitled' : note.title,
                                style: GoogleFonts.poppins(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                    color: isDark
                                        ? Colors.white
                                        : AppTheme.primaryColor),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (note.content.isNotEmpty)
                                    Text(note.preview,
                                        style: GoogleFonts.poppins(
                                            fontSize: 12, color: Colors.grey),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      if (note.deletedAt != null)
                                        Text(
                                          'Deleted ${DateFormat('MMM d').format(note.deletedAt!)}',
                                          style: GoogleFonts.poppins(
                                              fontSize: 11, color: Colors.grey),
                                        ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: days <= 3
                                              ? Colors.red.withValues(alpha: 0.1)
                                              : Colors.orange
                                                  .withValues(alpha: 0.1),
                                          borderRadius:
                                              BorderRadius.circular(20),
                                        ),
                                        child: Text(
                                          '$days day${days == 1 ? '' : 's'} left',
                                          style: GoogleFonts.poppins(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600,
                                            color: days <= 3
                                                ? Colors.red
                                                : Colors.orange.shade800,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    onPressed: () => _restore(note),
                                    icon: const Icon(Icons.restore_rounded,
                                        size: 20, color: Colors.green),
                                    tooltip: 'Restore',
                                  ),
                                  IconButton(
                                    onPressed: () => _deletePermanently(note),
                                    icon: const Icon(Icons.delete_forever_rounded,
                                        size: 20, color: Colors.red),
                                    tooltip: 'Delete Forever',
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
    );
  }
}
