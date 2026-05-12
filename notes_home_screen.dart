import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../app_route.dart';
import '../app_theme.dart';
import '../models/note_model.dart';
import '../providers/settings_provider.dart';
import '../services/auth_service.dart';
import '../services/note_service.dart';
import '../services/profile_service.dart';
import '../services/sync_service.dart';
import 'notes_editor_screen.dart';

enum ViewMode { list, card, grid }

class NotesHomeScreen extends StatefulWidget {
  const NotesHomeScreen({super.key});

  @override
  State<NotesHomeScreen> createState() => _NotesHomeScreenState();
}

class _NotesHomeScreenState extends State<NotesHomeScreen> {
  final _noteService = NoteService();
  final _auth = AuthService();
  final _searchCtrl = TextEditingController();

  List<NoteModel> _notes = [];
  String _searchQuery = '';
  ViewMode _viewMode = ViewMode.list;
  bool _initialLoaded = false;
  Timer? _debounce;
  UserProfile? _profile;

  @override
  void initState() {
    super.initState();
    _loadNotes();
    _loadProfile();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final settings = context.read<SettingsProvider>();
      final sync = context.read<SyncService>();
      sync.init(settings.syncEnabled);
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _loadNotes() async {
    try {
      final notes = await _noteService.getActiveNotes();
      if (mounted) {
        setState(() { _notes = notes; _initialLoaded = true; });
      }
    } catch (_) {
      if (mounted) setState(() => _initialLoaded = true);
    }
  }

  Future<void> _loadProfile() async {
    try {
      final p = await ProfileService.getCurrentProfile()
          .timeout(const Duration(seconds: 6));
      if (mounted) setState(() => _profile = p);
    } catch (_) {}
  }

  List<NoteModel> get _filtered {
    if (_searchQuery.isEmpty) return _notes;
    final q = _searchQuery.toLowerCase();
    return _notes
        .where((n) =>
            n.title.toLowerCase().contains(q) ||
            n.content.toLowerCase().contains(q))
        .toList();
  }

  void _onSearchChanged(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _searchQuery = v);
    });
  }

  Future<void> _deleteNote(NoteModel note) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Move to Trash?',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
        content: Text(
          'The note will be kept in trash for 30 days.',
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
            child: Text('Delete', style: GoogleFonts.poppins()),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await _noteService.softDeleteNote(note);
      await _loadNotes();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Note moved to trash',
              style: GoogleFonts.poppins(fontSize: 13)),
          action: SnackBarAction(
            label: 'Undo',
            textColor: AppTheme.accentColor,
            onPressed: () async {
              await _noteService.restoreNote(note);
              await _loadNotes();
            },
          ),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          margin: const EdgeInsets.all(16),
        ));
      }
    }
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  Future<void> _openEditor({NoteModel? note}) async {
    await Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => NoteEditorScreen(note: note),
        transitionsBuilder: (_, animation, __, child) => SlideTransition(
          position: Tween<Offset>(begin: const Offset(1, 0), end: Offset.zero)
              .animate(CurvedAnimation(
                  parent: animation, curve: Curves.easeOutCubic)),
          child: child,
        ),
        transitionDuration: const Duration(milliseconds: 350),
      ),
    );
    _loadNotes();
  }

  Color _noteColor(NoteModel note) {
    try {
      final clean = note.color.replaceFirst('#', '');
      return Color(int.parse('FF$clean', radix: 16));
    } catch (_) {
      return Colors.white;
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = _auth.currentUserEmail ?? '';
    final name = _profile?.displayName ?? email.split('@').first;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final settingsProvider = context.watch<SettingsProvider>();
    final filtered = _filtered;

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          color: AppTheme.accentColor,
          onRefresh: _loadNotes,
          child: CustomScrollView(
            slivers: [
              // Header
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${_greeting()},',
                                style: GoogleFonts.poppins(
                                    fontSize: 14, color: Colors.grey)),
                            Text(
                              name,
                              style: GoogleFonts.poppins(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: isDark ? Colors.white : AppTheme.primaryColor,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      if (settingsProvider.syncEnabled)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Icon(Icons.cloud_done_rounded,
                              size: 20, color: Colors.green.shade400),
                        ),
                      GestureDetector(
                        onTap: () => Navigator.pushNamed(context, AppRouter.settings)
                            .then((_) => _loadProfile()),
                        child: CircleAvatar(
                          radius: 20,
                          backgroundColor:
                              AppTheme.accentColor.withValues(alpha: 0.15),
                          backgroundImage: _profile?.avatarUrl != null
                              ? NetworkImage(_profile!.avatarUrl!) as ImageProvider
                              : null,
                          child: _profile?.avatarUrl == null
                              ? Text(
                                  name.isNotEmpty ? name[0].toUpperCase() : 'U',
                                  style: GoogleFonts.poppins(
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.accentColor),
                                )
                              : null,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Search + View toggle
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchCtrl,
                          onChanged: _onSearchChanged,
                          style: GoogleFonts.poppins(fontSize: 14),
                          decoration: InputDecoration(
                            hintText: 'Search notes...',
                            hintStyle: GoogleFonts.poppins(
                                color: Colors.grey, fontSize: 14),
                            prefixIcon: const Icon(Icons.search_rounded,
                                color: Colors.grey, size: 20),
                            suffixIcon: _searchQuery.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear_rounded,
                                        size: 18, color: Colors.grey),
                                    onPressed: () {
                                      _searchCtrl.clear();
                                      setState(() => _searchQuery = '');
                                    },
                                  )
                                : null,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      PopupMenuButton<ViewMode>(
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        icon: Icon(
                          _viewMode == ViewMode.list
                              ? Icons.view_list_rounded
                              : _viewMode == ViewMode.card
                                  ? Icons.view_agenda_rounded
                                  : Icons.grid_view_rounded,
                          color: AppTheme.accentColor,
                        ),
                        onSelected: (v) => setState(() => _viewMode = v),
                        itemBuilder: (_) => [
                          PopupMenuItem(
                              value: ViewMode.list,
                              child: Row(children: [
                                const Icon(Icons.view_list_rounded, size: 18),
                                const SizedBox(width: 10),
                                Text('List View', style: GoogleFonts.poppins()),
                              ])),
                          PopupMenuItem(
                              value: ViewMode.card,
                              child: Row(children: [
                                const Icon(Icons.view_agenda_rounded, size: 18),
                                const SizedBox(width: 10),
                                Text('Card View', style: GoogleFonts.poppins()),
                              ])),
                          PopupMenuItem(
                              value: ViewMode.grid,
                              child: Row(children: [
                                const Icon(Icons.grid_view_rounded, size: 18),
                                const SizedBox(width: 10),
                                Text('Grid View', style: GoogleFonts.poppins()),
                              ])),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // Notes count
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _searchQuery.isNotEmpty
                            ? '${filtered.length} result${filtered.length == 1 ? '' : 's'}'
                            : '${_notes.length} note${_notes.length == 1 ? '' : 's'}',
                        style: GoogleFonts.poppins(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              ),

              // Notes list / empty state
              if (!_initialLoaded)
                const SliverToBoxAdapter(child: SizedBox.shrink())
              else if (filtered.isEmpty)
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 300,
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.note_add_outlined,
                              size: 64,
                              color: Colors.grey.withValues(alpha: 0.4)),
                          const SizedBox(height: 16),
                          Text(
                            _searchQuery.isNotEmpty
                                ? 'No notes match your search'
                                : 'No notes yet',
                            style: GoogleFonts.poppins(
                                fontSize: 16,
                                color: Colors.grey,
                                fontWeight: FontWeight.w500),
                          ),
                          if (_searchQuery.isEmpty) ...[
                            const SizedBox(height: 8),
                            Text('Tap + to create your first note',
                                style: GoogleFonts.poppins(
                                    fontSize: 13, color: Colors.grey)),
                          ],
                        ],
                      ),
                    ),
                  ),
                )
              else if (_viewMode == ViewMode.grid)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 100),
                  sliver: SliverMasonryGrid.count(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childCount: filtered.length,
                    itemBuilder: (ctx, i) {
                      final note = filtered[i];
                      return _NoteCard(
                        note: note,
                        isDark: isDark,
                        bgColor: _noteColor(note),
                        onTap: () => _openEditor(note: note),
                        onDelete: () => _deleteNote(note),
                        onShare: () => Navigator.pushNamed(
                            context, AppRouter.shareNote,
                            arguments: note),
                      );
                    },
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 100),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (ctx, i) {
                        final note = filtered[i];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _NoteCard(
                            note: note,
                            isDark: isDark,
                            bgColor: _noteColor(note),
                            isCard: _viewMode == ViewMode.card,
                            onTap: () => _openEditor(note: note),
                            onDelete: () => _deleteNote(note),
                            onShare: () => Navigator.pushNamed(
                                context, AppRouter.shareNote,
                                arguments: note),
                          ),
                        ).animate().fadeIn(duration: 200.ms).slideY(begin: 0.05);
                      },
                      childCount: filtered.length,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openEditor(),
        backgroundColor: AppTheme.accentColor,
        child: const Icon(Icons.add_rounded, color: Colors.white, size: 28),
      ),
    );
  }
}

class _NoteCard extends StatelessWidget {
  final NoteModel note;
  final bool isDark;
  final Color bgColor;
  final bool isCard;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final VoidCallback onShare;

  const _NoteCard({
    required this.note,
    required this.isDark,
    required this.bgColor,
    required this.onTap,
    required this.onDelete,
    required this.onShare,
    this.isCard = false,
  });

  @override
  Widget build(BuildContext context) {
    final isWhite = note.color == '#FFFFFF' || note.color == '#1A1A2E';
    final cardBg = isWhite
        ? (isDark ? AppTheme.cardDark : Colors.white)
        : bgColor;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.withValues(alpha: 0.12)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    note.title.isEmpty ? 'Untitled' : note.title,
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: isDark || !isWhite
                          ? Colors.white
                          : AppTheme.primaryColor,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                PopupMenuButton<String>(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  icon: Icon(Icons.more_vert_rounded,
                      size: 18,
                      color: isDark || !isWhite
                          ? Colors.white54
                          : Colors.grey),
                  onSelected: (v) {
                    if (v == 'delete') onDelete();
                    if (v == 'share') onShare();
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'share',
                      child: Row(children: [
                        const Icon(Icons.share_outlined,
                            size: 16, color: AppTheme.accentColor),
                        const SizedBox(width: 10),
                        Text('Share', style: GoogleFonts.poppins(fontSize: 13)),
                      ]),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(children: [
                        const Icon(Icons.delete_outline_rounded,
                            size: 16, color: Colors.red),
                        const SizedBox(width: 10),
                        Text('Delete',
                            style: GoogleFonts.poppins(
                                fontSize: 13, color: Colors.red)),
                      ]),
                    ),
                  ],
                ),
              ],
            ),
            if (note.content.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                note.preview,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  height: 1.5,
                  color: isDark || !isWhite
                      ? Colors.white60
                      : Colors.black54,
                ),
                maxLines: isCard ? 4 : 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            const SizedBox(height: 10),
            Text(
              DateFormat('MMM d, yyyy').format(note.updatedAt),
              style: GoogleFonts.poppins(
                  fontSize: 10,
                  color: isDark || !isWhite ? Colors.white38 : Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}
