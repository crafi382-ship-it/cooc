import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../app_theme.dart';
import '../services/note_service.dart';
import '../services/share_service.dart';
import '../services/sync_service.dart';

class ViewSharedNoteScreen extends StatefulWidget {
  const ViewSharedNoteScreen({super.key});

  @override
  State<ViewSharedNoteScreen> createState() => _ViewSharedNoteScreenState();
}

class _ViewSharedNoteScreenState extends State<ViewSharedNoteScreen> {
  final _tokenCtrl = TextEditingController();
  final _noteService = NoteService();

  SharedNote? _note;
  bool _isSearching = false;
  bool _isSaving = false;
  bool _savedToMyNotes = false;
  String? _error;

  @override
  void dispose() {
    _tokenCtrl.dispose();
    super.dispose();
  }

  Future<void> _lookupToken() async {
    final token = _tokenCtrl.text.trim();
    if (token.isEmpty) {
      setState(() => _error = 'Please enter a share code.');
      return;
    }
    setState(() { _isSearching = true; _error = null; _note = null; _savedToMyNotes = false; });

    try {
      final note = await ShareService.getSharedNote(token);
      if (!mounted) return;
      setState(() {
        _note = note;
        _isSearching = false;
        _error = note == null
            ? 'No note found for that code. Please check and try again.'
            : null;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _isSearching = false;
          _error = 'Something went wrong. Please try again.';
        });
      }
    }
  }

  Future<void> _addToMyNotes() async {
    if (_note == null) return;
    setState(() => _isSaving = true);
    try {
      await _noteService.createNote(
        title: _note!.noteTitle?.isNotEmpty == true
            ? _note!.noteTitle!
            : 'Shared Note',
        content: _note!.noteContent ?? '',
        color: '#FFFFFF',
      );
      SyncService().syncNow().catchError((_) {});
      if (mounted) {
        setState(() { _isSaving = false; _savedToMyNotes = true; });
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Note added to your account!',
              style: GoogleFonts.poppins(fontSize: 13)),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          margin: const EdgeInsets.all(16),
        ));
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Could not save the note. Please try again.',
              style: GoogleFonts.poppins(fontSize: 13)),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          margin: const EdgeInsets.all(16),
        ));
      }
    }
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
        title: Text('Open Shared Note',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Token input
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.cardDark : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.withValues(alpha: 0.12)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Enter Share Code',
                    style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(height: 4),
                Text(
                  'Paste the 16-character code from the person who shared the note.',
                  style: GoogleFonts.poppins(
                      fontSize: 12, color: Colors.grey, height: 1.4),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _tokenCtrl,
                        style:
                            GoogleFonts.poppins(fontSize: 14, letterSpacing: 1.2),
                        textCapitalization: TextCapitalization.none,
                        decoration: InputDecoration(
                          hintText: 'a1b2c3d4e5f6g7h8',
                          hintStyle: GoogleFonts.poppins(
                              fontSize: 13, color: Colors.grey, letterSpacing: 0),
                          prefixIcon: const Icon(Icons.link_rounded,
                              size: 18, color: Colors.grey),
                          suffixIcon: _tokenCtrl.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear_rounded,
                                      size: 16, color: Colors.grey),
                                  onPressed: () {
                                    _tokenCtrl.clear();
                                    setState(() { _note = null; _error = null; });
                                  },
                                )
                              : null,
                        ),
                        onChanged: (_) => setState(() {}),
                        onSubmitted: (_) => _lookupToken(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.outlined(
                      onPressed: () async {
                        final data = await Clipboard.getData('text/plain');
                        if (data?.text != null) {
                          setState(() => _tokenCtrl.text = data!.text!.trim());
                        }
                      },
                      icon: const Icon(Icons.content_paste_rounded, size: 20),
                      tooltip: 'Paste',
                      style: IconButton.styleFrom(
                        foregroundColor: AppTheme.accentColor,
                        side: const BorderSide(color: AppTheme.accentColor),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _isSearching ? null : _lookupToken,
                    icon: _isSearching
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.search_rounded, size: 18),
                    label: Text(
                      _isSearching ? 'Searching...' : 'Find Note',
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Error
          if (_error != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.red.withValues(alpha: 0.2)),
              ),
              child: Row(children: [
                const Icon(Icons.error_outline_rounded,
                    color: Colors.red, size: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(_error!,
                      style:
                          GoogleFonts.poppins(fontSize: 13, color: Colors.red)),
                ),
              ]),
            ),
          ],

          // Found note
          if (_note != null) ...[
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.cardDark : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: AppTheme.accentColor.withValues(alpha: 0.3)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.green.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: Colors.green.withValues(alpha: 0.3)),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.check_circle_rounded,
                            size: 12, color: Colors.green),
                        const SizedBox(width: 4),
                        Text('Note Found',
                            style: GoogleFonts.poppins(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Colors.green)),
                      ]),
                    ),
                  ]),
                  const SizedBox(height: 16),
                  Text(
                    _note!.noteTitle?.isNotEmpty == true
                        ? _note!.noteTitle!
                        : 'Untitled',
                    style: GoogleFonts.poppins(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: isDark ? Colors.white : AppTheme.primaryColor,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Divider(color: Colors.grey.withValues(alpha: 0.2)),
                  const SizedBox(height: 12),
                  Text(
                    _note!.noteContent ?? '',
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      height: 1.7,
                      color: isDark ? Colors.white70 : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Shared ${DateFormat('MMM d, yyyy').format(_note!.createdAt)}',
                    style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: (_isSaving || _savedToMyNotes)
                          ? null
                          : _addToMyNotes,
                      icon: _isSaving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : Icon(
                              _savedToMyNotes
                                  ? Icons.check_rounded
                                  : Icons.add_rounded,
                              size: 18),
                      label: Text(
                        _isSaving
                            ? 'Saving...'
                            : _savedToMyNotes
                                ? 'Added to My Notes'
                                : 'Add to My Notes',
                        style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
