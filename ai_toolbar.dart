import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../app_theme.dart';
import '../services/ai_service.dart';

class AiToolbar extends StatefulWidget {
  final String text;
  final ValueChanged<String> onResult;
  final VoidCallback onDismiss;

  const AiToolbar({
    super.key,
    required this.text,
    required this.onResult,
    required this.onDismiss,
  });

  @override
  State<AiToolbar> createState() => _AiToolbarState();
}

class _AiToolbarState extends State<AiToolbar> {
  AiAction? _loading;

  Future<void> _run(AiAction action) async {
    setState(() => _loading = action);
    try {
      final result = await AiService.process(widget.text, action);
      if (!mounted) return;
      widget.onResult(result);
      widget.onDismiss();
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString().replaceAll('Exception: ', '');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Row(children: [
          const Icon(Icons.error_outline_rounded, color: Colors.white, size: 18),
          const SizedBox(width: 10),
          Expanded(child: Text(msg, style: GoogleFonts.poppins(fontSize: 13))),
        ]),
        backgroundColor: Colors.red.shade700,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 4),
      ));
    } finally {
      if (mounted) setState(() => _loading = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppTheme.accentColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.auto_awesome_rounded,
                    color: AppTheme.accentColor, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text('AI Writing Tools',
                    style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: isDark ? Colors.white : AppTheme.primaryColor)),
              ),
              IconButton(
                onPressed: _loading != null ? null : widget.onDismiss,
                icon: const Icon(Icons.close_rounded, size: 20),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text('Select text in the editor to process just that portion.',
              style: GoogleFonts.poppins(
                  fontSize: 11, color: Colors.grey, height: 1.4)),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _AiChip(icon: Icons.spellcheck_rounded, label: 'Proofread',
                  action: AiAction.proofread, loading: _loading, onTap: _run),
              _AiChip(icon: Icons.summarize_rounded, label: 'Summarize',
                  action: AiAction.summarize, loading: _loading, onTap: _run),
              _AiChip(icon: Icons.business_center_rounded, label: 'Professional',
                  action: AiAction.rewriteProfessional, loading: _loading, onTap: _run),
              _AiChip(icon: Icons.compress_rounded, label: 'Make Concise',
                  action: AiAction.rewriteConcise, loading: _loading, onTap: _run),
            ],
          ),
        ],
      ),
    );
  }
}

class _AiChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final AiAction action;
  final AiAction? loading;
  final ValueChanged<AiAction> onTap;

  const _AiChip({
    required this.icon, required this.label, required this.action,
    required this.loading, required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isLoading = loading == action;
    final disabled = loading != null;
    return GestureDetector(
      onTap: disabled ? null : () => onTap(action),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: isLoading
              ? AppTheme.accentColor
              : AppTheme.accentColor.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: disabled && !isLoading
                ? Colors.grey.withValues(alpha: 0.2)
                : AppTheme.accentColor.withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isLoading)
              const SizedBox(
                width: 14, height: 14,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
              )
            else
              Icon(icon,
                  size: 15,
                  color: disabled
                      ? Colors.grey.withValues(alpha: 0.5)
                      : AppTheme.accentColor),
            const SizedBox(width: 6),
            Text(label,
                style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isLoading
                        ? Colors.white
                        : (disabled
                            ? Colors.grey.withValues(alpha: 0.5)
                            : AppTheme.accentColor))),
          ],
        ),
      ),
    );
  }
}

Future<void> showAiToolbar({
  required BuildContext context,
  required String text,
  required ValueChanged<String> onResult,
}) async {
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => AiToolbar(
      text: text,
      onResult: onResult,
      onDismiss: () => Navigator.pop(context),
    ),
  );
}
