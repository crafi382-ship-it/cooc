import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../app_route.dart';
import '../app_theme.dart';
import '../providers/settings_provider.dart';
import '../providers/theme_provider.dart';
import '../services/admin_service.dart';
import '../services/auth_service.dart';
import '../services/profile_service.dart';
import '../services/sync_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _auth = AuthService();
  UserProfile? _profile;
  bool _isAdmin = false;
  bool _loadingProfile = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final profile = await ProfileService.getCurrentProfile()
          .timeout(const Duration(seconds: 6));
      final isAdmin = await AdminService.isCurrentUserAdmin()
          .timeout(const Duration(seconds: 6));
      if (mounted) {
        setState(() {
          _profile = profile;
          _isAdmin = isAdmin;
          _loadingProfile = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingProfile = false);
    }
  }

  Future<void> _signOut() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title:
            Text('Sign Out?', style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
        content: Text(
          'You will be signed out of your account.',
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
            child: Text('Sign Out', style: GoogleFonts.poppins()),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await _auth.logout();
      if (mounted) {
        Navigator.of(context)
            .pushNamedAndRemoveUntil(AppRouter.login, (_) => false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final themeProvider = context.watch<ThemeProvider>();
    final settingsProvider = context.watch<SettingsProvider>();
    final syncService = context.read<SyncService>();
    final email = _auth.currentUserEmail ?? '';
    final displayName = _profile?.displayName ?? email.split('@').first;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_ios_rounded),
        ),
        title: Text('Settings',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          // Profile card
          GestureDetector(
            onTap: () => Navigator.pushNamed(context, AppRouter.profile)
                .then((_) => _loadProfile()),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.primaryColor, Color(0xFF0F3460)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryColor.withValues(alpha: 0.4),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  _loadingProfile
                      ? const CircleAvatar(
                          radius: 28,
                          backgroundColor: Colors.white12,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white54),
                        )
                      : CircleAvatar(
                          radius: 28,
                          backgroundColor: Colors.white12,
                          backgroundImage: _profile?.avatarUrl != null
                              ? NetworkImage(_profile!.avatarUrl!)
                                  as ImageProvider
                              : null,
                          child: _profile?.avatarUrl == null
                              ? Text(
                                  displayName.isNotEmpty
                                      ? displayName[0].toUpperCase()
                                      : 'U',
                                  style: GoogleFonts.poppins(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white),
                                )
                              : null,
                        ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(displayName,
                            style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 16)),
                        Text(email,
                            style: GoogleFonts.poppins(
                                color: Colors.white60, fontSize: 12),
                            overflow: TextOverflow.ellipsis),
                        if (_isAdmin) ...[
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppTheme.accentColor.withValues(alpha: 0.3),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text('Admin',
                                style: GoogleFonts.poppins(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white)),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: Colors.white38),
                ],
              ),
            ),
          ),

          const SizedBox(height: 28),

          // Appearance
          _SectionHeader(label: 'Appearance'),
          const SizedBox(height: 12),
          _SettingCard(
            child: SwitchListTile(
              value: themeProvider.isDark,
              onChanged: (v) => themeProvider.setDark(v),
              activeColor: AppTheme.accentColor,
              title: Text('Dark Mode',
                  style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600, fontSize: 14)),
              subtitle: Text('Switch between light and dark themes',
                  style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey)),
              secondary: Icon(
                themeProvider.isDark
                    ? Icons.dark_mode_rounded
                    : Icons.light_mode_rounded,
                color: AppTheme.accentColor,
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Cloud Sync
          _SectionHeader(label: 'Cloud Sync'),
          const SizedBox(height: 12),
          _SettingCard(
            child: SwitchListTile(
              value: settingsProvider.syncEnabled,
              onChanged: (v) {
                settingsProvider.setSyncEnabled(v);
                syncService.setSyncEnabled(v);
              },
              activeColor: AppTheme.accentColor,
              title: Text('Sync to Cloud',
                  style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600, fontSize: 14)),
              subtitle: Text(
                settingsProvider.syncEnabled
                    ? 'Notes sync automatically when online'
                    : 'Notes stored locally only',
                style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey),
              ),
              secondary: Icon(
                settingsProvider.syncEnabled
                    ? Icons.cloud_done_rounded
                    : Icons.cloud_off_rounded,
                color: settingsProvider.syncEnabled ? Colors.green : Colors.grey,
              ),
            ),
          ),
          if (settingsProvider.syncEnabled) ...[
            const SizedBox(height: 10),
            _SettingCard(
              child: ListTile(
                leading: const Icon(Icons.sync_rounded,
                    color: AppTheme.accentColor),
                title: Text('Sync Now',
                    style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600, fontSize: 14)),
                subtitle: Text('Manually push and pull notes from cloud',
                    style:
                        GoogleFonts.poppins(fontSize: 12, color: Colors.grey)),
                trailing: const Icon(Icons.chevron_right_rounded,
                    color: Colors.grey),
                onTap: () async {
                  await syncService.syncNow();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text('Sync complete!',
                          style: GoogleFonts.poppins(fontSize: 13)),
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      margin: const EdgeInsets.all(16),
                    ));
                  }
                },
              ),
            ),
          ],

          const SizedBox(height: 24),

          // Notes
          _SectionHeader(label: 'Notes'),
          const SizedBox(height: 12),
          _SettingCard(
            child: ListTile(
              leading: const Icon(Icons.delete_outline_rounded,
                  color: Colors.orange),
              title: Text('Trash',
                  style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600, fontSize: 14)),
              subtitle: Text('View and restore deleted notes (30 days)',
                  style:
                      GoogleFonts.poppins(fontSize: 12, color: Colors.grey)),
              trailing: const Icon(Icons.chevron_right_rounded,
                  color: Colors.grey),
              onTap: () => Navigator.pushNamed(context, AppRouter.trash),
            ),
          ),
          const SizedBox(height: 10),
          _SettingCard(
            child: ListTile(
              leading: const Icon(Icons.share_outlined,
                  color: AppTheme.accentColor),
              title: Text('Open Shared Note',
                  style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600, fontSize: 14)),
              subtitle: Text('Enter a share code to view someone\'s note',
                  style:
                      GoogleFonts.poppins(fontSize: 12, color: Colors.grey)),
              trailing: const Icon(Icons.chevron_right_rounded,
                  color: Colors.grey),
              onTap: () =>
                  Navigator.pushNamed(context, AppRouter.viewSharedNote),
            ),
          ),

          if (_isAdmin) ...[
            const SizedBox(height: 24),
            _SectionHeader(label: 'Admin'),
            const SizedBox(height: 12),
            _SettingCard(
              child: ListTile(
                leading: const Icon(Icons.admin_panel_settings_rounded,
                    color: AppTheme.accentColor),
                title: Text('Admin Panel',
                    style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600, fontSize: 14)),
                subtitle: Text('Manage API keys and app settings',
                    style: GoogleFonts.poppins(
                        fontSize: 12, color: Colors.grey)),
                trailing: const Icon(Icons.chevron_right_rounded,
                    color: Colors.grey),
                onTap: () => Navigator.pushNamed(context, AppRouter.admin),
              ),
            ),
          ],

          const SizedBox(height: 24),

          // Account
          _SectionHeader(label: 'Account'),
          const SizedBox(height: 12),
          _SettingCard(
            child: ListTile(
              leading: const Icon(Icons.logout_rounded, color: Colors.red),
              title: Text('Sign Out',
                  style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: Colors.red)),
              onTap: _signOut,
            ),
          ),

          const SizedBox(height: 32),
          Center(
            child: Text('LUNotebook v1.0.0',
                style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey)),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String label;
  const _SectionHeader({required this.label});

  @override
  Widget build(BuildContext context) {
    return Text(
      label.toUpperCase(),
      style: GoogleFonts.poppins(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.2,
        color: AppTheme.accentColor,
      ),
    );
  }
}

class _SettingCard extends StatelessWidget {
  final Widget child;
  const _SettingCard({required this.child});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppTheme.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.12)),
      ),
      child: child,
    );
  }
}
