import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../app_theme.dart';
import '../models/note_model.dart';
import '../services/share_service.dart';

class ShareNoteScreen extends StatefulWidget {
  final NoteModel note;
  const ShareNoteScreen({super.key, required this.note});

  @override
  State<ShareNoteScreen> createState() => _ShareNoteScreenState();
}

class _ShareNoteScreenState extends State<ShareNoteScreen> {
  List<SharedNote> _shares = [];
  bool _isLoading = true;
  bool _isCreating = false;
  final _emailCtrl = TextEditingController();
  bool _canEdit = false;

  @override
  void initState() {
    super.initState();
    _loadShares();
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadShares() async {
    setState(() => _isLoading = true);
    final all = await ShareService.getMySharedNotes();
    final forThisNote = all.where((s) => s.noteId == widget.note.id).toList();
    if (mounted) setState(() { _shares = forThisNote; _isLoading = false; });
  }

  Future<void> _createShare() async {
    setState(() => _isCreating = true);
    try {
      final share = await ShareService.shareNote(
        widget.note,
        sharedWithEmail: _emailCtrl.text.trim().isEmpty
            ? null
            : _emailCtrl.text.trim(),
        canEdit: _canEdit,
      );
      _emailCtrl.clear();
      await _loadShares();
      await Clipboard.setData(ClipboardData(text: share.shareToken));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
            'Share code copied: ${share.shareToken}',
            style: GoogleFonts.poppins(fontSize: 13),
          ),
          action: SnackBarAction(
              label: 'OK',
              textColor: AppTheme.accentColor,
              onPressed: () {}),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          margin: const EdgeInsets.all(16),
          duration: const Duration(seconds: 5),
        ));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
            e.toString().replaceAll('Exception: ', ''),
            style: GoogleFonts.poppins(fontSize: 13),
          ),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          margin: const EdgeInsets.all(16),
        ));
      }
    } finally {
      if (mounted) setState(() => _isCreating = false);
    }
  }

  Future<void> _revokeShare(SharedNote share) async {
    try {
      await ShareService.revokeShare(share.id);
      await _loadShares();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Share link revoked',
              style: GoogleFonts.poppins(fontSize: 13)),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          margin: const EdgeInsets.all(16),
        ));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
            e.toString().replaceAll('Exception: ', ''),
            style: GoogleFonts.poppins(fontSize: 13),
          ),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          margin: const EdgeInsets.all(16),
        ));
      }
    }
  }

  void _copyToken(String token) {
    Clipboard.setData(ClipboardData(text: token));
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('Code copied!', style: GoogleFonts.poppins(fontSize: 13)),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      margin: const EdgeInsets.all(16),
      duration: const Duration(seconds: 2),
    ));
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
        title: Text('Share Note',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Note preview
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
                Row(children: [
                  const Icon(Icons.note_alt_outlined,
                      size: 16, color: AppTheme.accentColor),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.note.title.isEmpty ? 'Untitled' : widget.note.title,
                      style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w700, fontSize: 14),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ]),
                if (widget.note.content.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(widget.note.preview,
                      style: GoogleFonts.poppins(
                          fontSize: 12, color: Colors.grey, height: 1.4),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis),
                ],
              ],
            ),
          ),

          const SizedBox(height: 24),
          Text('CREATE SHARE LINK',
              style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  color: AppTheme.accentColor)),
          const SizedBox(height: 12),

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
                TextField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  style: GoogleFonts.poppins(fontSize: 13),
                  decoration: InputDecoration(
                    labelText: 'Share with (optional email)',
                    hintText: 'Leave empty for public link',
                    hintStyle:
                        GoogleFonts.poppins(fontSize: 12, color: Colors.grey),
                    prefixIcon: const Icon(Icons.email_outlined,
                        size: 18, color: Colors.grey),
                  ),
                ),
                const SizedBox(height: 14),
                SwitchListTile(
                  value: _canEdit,
                  onChanged: (v) => setState(() => _canEdit = v),
                  activeColor: AppTheme.accentColor,
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text('Allow editing',
                      style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w600, fontSize: 13)),
                  subtitle: Text('Recipient can modify the note content',
                      style:
                          GoogleFonts.poppins(fontSize: 11, color: Colors.grey)),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _isCreating ? null : _createShare,
                    icon: _isCreating
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.share_rounded, size: 18),
                    label: Text(
                      _isCreating ? 'Creating...' : 'Generate Share Code',
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Center(
                  child: Text(
                    'The recipient enters this code in their app to view your note.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                        fontSize: 11, color: Colors.grey, height: 1.4),
                  ),
                ),
              ],
            ),
          ),

          if (!_isLoading && _shares.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text('ACTIVE SHARE LINKS',
                style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                    color: AppTheme.accentColor)),
            const SizedBox(height: 12),
            ..._shares.map((share) => Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isDark ? AppTheme.cardDark : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: Colors.grey.withValues(alpha: 0.12)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Expanded(
                          child: Row(children: [
                            const Icon(Icons.link_rounded,
                                size: 14, color: AppTheme.accentColor),
                            const SizedBox(width: 6),
                            Text(share.shareToken,
                                style: GoogleFonts.poppins(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                    color: AppTheme.accentColor)),
                          ]),
                        ),
                        IconButton(
                          onPressed: () => _copyToken(share.shareToken),
                          icon: const Icon(Icons.copy_rounded,
                              size: 16, color: Colors.grey),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          tooltip: 'Copy code',
                        ),
                        const SizedBox(width: 10),
                        IconButton(
                          onPressed: () => _revokeShare(share),
                          icon: const Icon(Icons.link_off_rounded,
                              size: 16, color: Colors.red),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          tooltip: 'Revoke',
                        ),
                      ]),
                      const SizedBox(height: 6),
                      Wrap(spacing: 8, children: [
                        _Badge(
                          label: share.canEdit ? 'Can Edit' : 'View Only',
                          color: share.canEdit ? Colors.orange : Colors.blue,
                        ),
                        if (share.sharedWithEmail != null)
                          _Badge(label: share.sharedWithEmail!, color: Colors.purple),
                        _Badge(
                          label: DateFormat('MMM d, yyyy').format(share.createdAt),
                          color: Colors.grey,
                        ),
                      ]),
                    ],
                  ),
                )),
          ],
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color color;
  const _Badge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(label,
          style: GoogleFonts.poppins(
              fontSize: 10, fontWeight: FontWeight.w600, color: color)),
    );
  }
}
