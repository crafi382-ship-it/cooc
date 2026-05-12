import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../app_theme.dart';
import '../services/admin_service.dart';
import '../services/ai_service.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  List<GeminiKeyModel> _keys = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadKeys();
  }

  Future<void> _loadKeys() async {
    setState(() => _isLoading = true);
    final keys = await AdminService.getAllKeys();
    if (mounted) setState(() { _keys = keys; _isLoading = false; });
  }

  Future<void> _showAddDialog({GeminiKeyModel? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final keyCtrl = TextEditingController(text: existing?.keyValue ?? '');
    final prioCtrl =
        TextEditingController(text: (existing?.priority ?? 0).toString());
    bool obscure = true;
    bool testing = false;
    bool? testResult;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            existing == null ? 'Add API Key' : 'Edit API Key',
            style:
                GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 16),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  style: GoogleFonts.poppins(fontSize: 13),
                  decoration: InputDecoration(
                    labelText: 'Key Name / Label',
                    hintText: 'e.g. Primary Key, Backup 1',
                    hintStyle: GoogleFonts.poppins(fontSize: 12),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: keyCtrl,
                  obscureText: obscure,
                  style: GoogleFonts.poppins(fontSize: 13),
                  decoration: InputDecoration(
                    labelText: 'API Key',
                    hintText: 'sk-or-v1-...',
                    hintStyle: GoogleFonts.poppins(fontSize: 12),
                    suffixIcon: IconButton(
                      icon: Icon(
                          obscure
                              ? Icons.visibility_off_rounded
                              : Icons.visibility_rounded,
                          size: 18),
                      onPressed: () => setS(() => obscure = !obscure),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: prioCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: GoogleFonts.poppins(fontSize: 13),
                  decoration: InputDecoration(
                    labelText: 'Priority (0 = highest)',
                    hintText: '0',
                    hintStyle: GoogleFonts.poppins(fontSize: 12),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: testing
                        ? null
                        : () async {
                            setS(() { testing = true; testResult = null; });
                            final ok = await AiService.testKey();
                            setS(() { testing = false; testResult = ok; });
                          },
                    icon: testing
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : Icon(
                            testResult == null
                                ? Icons.science_outlined
                                : testResult!
                                    ? Icons.check_circle_rounded
                                    : Icons.cancel_rounded,
                            size: 16,
                            color: testResult == null
                                ? AppTheme.accentColor
                                : testResult!
                                    ? Colors.green
                                    : Colors.red,
                          ),
                    label: Text(
                      testing
                          ? 'Testing...'
                          : testResult == null
                              ? 'Test Key'
                              : testResult!
                                  ? 'Key is valid!'
                                  : 'Key failed!',
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        color: testResult == null
                            ? AppTheme.accentColor
                            : testResult!
                                ? Colors.green
                                : Colors.red,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(
                        color: testResult == null
                            ? AppTheme.accentColor
                            : testResult!
                                ? Colors.green
                                : Colors.red,
                      ),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child:
                  Text('Cancel', style: GoogleFonts.poppins(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: () async {
                final name = nameCtrl.text.trim();
                final key = keyCtrl.text.trim();
                final prio = int.tryParse(prioCtrl.text) ?? 0;
                if (key.isEmpty) return;
                Navigator.pop(ctx);
                try {
                  if (existing == null) {
                    await AdminService.addKey(
                        name: name.isEmpty ? 'Key ${_keys.length + 1}' : name,
                        keyValue: key,
                        priority: prio);
                  } else {
                    await AdminService.updateKey(existing.id,
                        name: name, keyValue: key, priority: prio);
                  }
                  await _loadKeys();
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(
                        e.toString().replaceAll('Exception: ', ''),
                        style: GoogleFonts.poppins(fontSize: 13),
                      ),
                      backgroundColor: Colors.red.shade700,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      margin: const EdgeInsets.all(16),
                    ));
                  }
                }
              },
              child: Text(existing == null ? 'Add Key' : 'Save',
                  style: GoogleFonts.poppins()),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteKey(GeminiKeyModel key) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Delete "${key.name}"?',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
        content: Text(
          'This key will be permanently removed.',
          style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child:
                Text('Cancel', style: GoogleFonts.poppins(color: Colors.grey)),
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
      try {
        await AdminService.deleteKey(key.id);
        await _loadKeys();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', ''),
                style: GoogleFonts.poppins(fontSize: 13)),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            margin: const EdgeInsets.all(16),
          ));
        }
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
        title: Text('Admin Panel',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
        actions: [
          IconButton(onPressed: _loadKeys, icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddDialog,
        backgroundColor: AppTheme.accentColor,
        child: const Icon(Icons.add_rounded, color: Colors.white),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.accentColor))
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                // Header card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppTheme.accentColor, Color(0xFFc23152)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        const Icon(Icons.admin_panel_settings_rounded,
                            color: Colors.white, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'API Key Management',
                          style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 14),
                        ),
                      ]),
                      const SizedBox(height: 8),
                      Text(
                        'Keys are tried in priority order (lowest number first). If a key fails, the next one is used automatically.',
                        style: GoogleFonts.poppins(
                            color: Colors.white70, fontSize: 12, height: 1.5),
                      ),
                      const SizedBox(height: 10),
                      Row(children: [
                        _StatChip(label: '${_keys.length} Total',
                            icon: Icons.key_rounded),
                        const SizedBox(width: 8),
                        _StatChip(
                            label: '${_keys.where((k) => k.isActive).length} Active',
                            icon: Icons.check_circle_rounded),
                      ]),
                    ],
                  ),
                ),

                const SizedBox(height: 20),
                Text('API KEYS',
                    style: GoogleFonts.poppins(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                        color: AppTheme.accentColor)),
                const SizedBox(height: 12),

                if (_keys.isEmpty)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.key_off_rounded,
                              size: 48,
                              color: Colors.grey.withValues(alpha: 0.5)),
                          const SizedBox(height: 12),
                          Text('No API keys yet',
                              style: GoogleFonts.poppins(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey)),
                          const SizedBox(height: 6),
                          Text('Tap + to add your first key',
                              style: GoogleFonts.poppins(
                                  fontSize: 13, color: Colors.grey)),
                        ],
                      ),
                    ),
                  )
                else
                  ..._keys.map((key) => Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isDark ? AppTheme.cardDark : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                              color: Colors.grey.withValues(alpha: 0.12)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: (key.isActive ? Colors.green : Colors.grey)
                                      .withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(Icons.key_rounded,
                                    size: 16,
                                    color: key.isActive
                                        ? Colors.green
                                        : Colors.grey),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(key.name,
                                        style: GoogleFonts.poppins(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 14)),
                                    Text(key.maskedKey,
                                        style: GoogleFonts.poppins(
                                            fontSize: 12,
                                            color: Colors.grey,
                                            letterSpacing: 1)),
                                  ],
                                ),
                              ),
                              Switch(
                                value: key.isActive,
                                onChanged: (v) async {
                                  await AdminService.toggleKey(key.id, v);
                                  await _loadKeys();
                                },
                                activeColor: AppTheme.accentColor,
                              ),
                            ]),
                            const SizedBox(height: 10),
                            Row(children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: Colors.grey.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text('Priority: ${key.priority}',
                                    style: GoogleFonts.poppins(
                                        fontSize: 11, color: Colors.grey)),
                              ),
                              const Spacer(),
                              TextButton(
                                onPressed: () =>
                                    _showAddDialog(existing: key),
                                child: Text('Edit',
                                    style: GoogleFonts.poppins(
                                        fontSize: 12,
                                        color: AppTheme.accentColor,
                                        fontWeight: FontWeight.w600)),
                              ),
                              TextButton(
                                onPressed: () => _deleteKey(key),
                                child: Text('Delete',
                                    style: GoogleFonts.poppins(
                                        fontSize: 12,
                                        color: Colors.red,
                                        fontWeight: FontWeight.w600)),
                              ),
                            ]),
                          ],
                        ),
                      )),
              ],
            ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final IconData icon;
  const _StatChip({required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 13, color: Colors.white),
        const SizedBox(width: 5),
        Text(label,
            style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.white)),
      ]),
    );
  }
}
