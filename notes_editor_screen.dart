import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../app_theme.dart';
import '../models/note_model.dart';
import '../services/note_service.dart';
import '../services/sync_service.dart';
import '../widgets/ai_toolbar.dart';
import '../widgets/background_picker.dart';

Color hexToColor(String hex) {
  final clean = hex.replaceFirst('#', '');
  return Color(int.parse('FF$clean', radix: 16));
}

class NoteEditorScreen extends StatefulWidget {
  final NoteModel? note;
  const NoteEditorScreen({super.key, this.note});

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  late TextEditingController _titleCtrl;
  late TextEditingController _contentCtrl;
  final _noteService = NoteService();
  bool _isSaving = false;
  bool _hasChanges = false;
  String _color = '#FFFFFF';
  bool _hasSelection = false;

  bool get _isEditing => widget.note != null;

  @override
  void initState() {
    super.initState();
    final n = widget.note;
    _titleCtrl = TextEditingController(text: n?.title ?? '');
    _contentCtrl = TextEditingController(text: n?.content ?? '');
    _color = n?.color ?? '#FFFFFF';
    _titleCtrl.addListener(_onTextChanged);
    _contentCtrl.addListener(_onContentChanged);
  }

  void _onTextChanged() {
    if (!_hasChanges) setState(() => _hasChanges = true);
  }

  void _onContentChanged() {
    if (!_hasChanges) setState(() => _hasChanges = true);
    final sel = _contentCtrl.selection;
    final hasSelection = sel.isValid && !sel.isCollapsed;
    if (hasSelection != _hasSelection) {
      setState(() => _hasSelection = hasSelection);
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _contentCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveAndExit() async {
    if (_titleCtrl.text.trim().isEmpty && _contentCtrl.text.trim().isEmpty) {
      if (mounted) Navigator.pop(context);
      return;
    }
    if (!_hasChanges && _isEditing) {
      if (mounted) Navigator.pop(context);
      return;
    }
    setState(() => _isSaving = true);
    try {
      if (_isEditing) {
        await _noteService.updateNote(widget.note!.copyWith(
          title: _titleCtrl.text.trim(),
          content: _contentCtrl.text.trim(),
          color: _color,
        ));
      } else {
        await _noteService.createNote(
          title: _titleCtrl.text.trim(),
          content: _contentCtrl.text.trim(),
          color: _color,
        );
      }
      // Silent background sync
      SyncService().syncNow().catchError((_) {});
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Note saved locally.',
              style: GoogleFonts.poppins(fontSize: 13)),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          margin: const EdgeInsets.all(16),
        ));
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
        Navigator.pop(context);
      }
    }
  }

  Future<void> _pickColor() async {
    await showBackgroundPicker(
      context: context,
      currentColor: _color,
      onColorSelected: (c) => setState(() {
        _color = c;
        _hasChanges = true;
      }),
    );
  }

  String get _selectedText {
    final sel = _contentCtrl.selection;
    if (sel.isValid && !sel.isCollapsed) {
      return _contentCtrl.text.substring(sel.start, sel.end);
    }
    return _contentCtrl.text;
  }

  void _applyAiResult(String result) {
    final sel = _contentCtrl.selection;
    final text = _contentCtrl.text;
    if (sel.isValid && !sel.isCollapsed) {
      final newText = text.replaceRange(sel.start, sel.end, result);
      _contentCtrl.value = TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: sel.start + result.length),
      );
    } else {
      _contentCtrl.value = TextEditingValue(
        text: result,
        selection: TextSelection.collapsed(offset: result.length),
      );
    }
    setState(() => _hasChanges = true);
  }

  void _showAiSheet() {
    showAiToolbar(
      context: context,
      text: _selectedText,
      onResult: _applyAiResult,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Color? bgColor;
    if (_color != '#FFFFFF' && _color != '#1A1A2E') {
      try {
        bgColor = hexToColor(_color);
      } catch (_) {}
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        await _saveAndExit();
      },
      child: Scaffold(
        backgroundColor:
            bgColor ?? (isDark ? AppTheme.primaryColor : AppTheme.surfaceLight),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            onPressed: _saveAndExit,
            icon: const Icon(Icons.arrow_back_ios_rounded),
          ),
          title: Text(
            _isEditing ? 'Edit Note' : 'New Note',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 18),
          ),
          actions: [
            IconButton(
              onPressed: _pickColor,
              icon: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: _color != '#FFFFFF' && _color != '#1A1A2E'
                      ? hexToColor(_color)
                      : (isDark ? Colors.white24 : Colors.black12),
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: isDark ? Colors.white38 : Colors.black26,
                      width: 1.5),
                ),
              ),
              tooltip: 'Note Color',
            ),
            if (_isSaving)
              const Padding(
                padding: EdgeInsets.only(right: 14),
                child: Center(
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: AppTheme.accentColor),
                  ),
                ),
              )
            else if (_hasChanges || !_isEditing)
              TextButton(
                onPressed: _saveAndExit,
                child: Text('Save',
                    style: GoogleFonts.poppins(
                        color: AppTheme.accentColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 15)),
              ),
          ],
        ),
        body: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _titleCtrl,
                    style: GoogleFonts.poppins(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: isDark ? Colors.white : AppTheme.primaryColor,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Title',
                      hintStyle: GoogleFonts.poppins(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: Colors.grey.withValues(alpha: 0.4)),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                      contentPadding: const EdgeInsets.symmetric(vertical: 8),
                    ),
                    textCapitalization: TextCapitalization.sentences,
                    maxLines: 2,
                    minLines: 1,
                  ),
                  Divider(color: Colors.grey.withValues(alpha: 0.2), height: 1),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _contentCtrl,
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      height: 1.8,
                      color: isDark ? Colors.white70 : Colors.black87,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Start writing...',
                      hintStyle: GoogleFonts.poppins(
                          fontSize: 15,
                          color: Colors.grey.withValues(alpha: 0.4)),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    maxLines: null,
                    keyboardType: TextInputType.multiline,
                    textCapitalization: TextCapitalization.sentences,
                    minLines: 12,
                  ),
                ],
              ),
            ),
            if (_hasSelection)
              Positioned(
                bottom: 24,
                right: 24,
                child: FloatingActionButton.extended(
                  heroTag: 'ai_btn',
                  onPressed: _showAiSheet,
                  backgroundColor: AppTheme.accentColor,
                  elevation: 6,
                  icon: const Icon(Icons.auto_awesome_rounded,
                      color: Colors.white, size: 18),
                  label: Text('AI Tools',
                      style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 13)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
