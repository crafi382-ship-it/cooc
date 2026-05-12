import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../app_theme.dart';

const List<String> kNoteColors = [
  '#FFFFFF', '#FFF9C4', '#B3E5FC', '#C8E6C9', '#FFCDD2',
  '#E1BEE7', '#FFE0B2', '#F0F4C3', '#B2EBF2', '#FFDDC1',
];

const List<String> kDarkNoteColors = [
  '#1A1A2E', '#2D2D44', '#0F3460', '#1B3A2D',
  '#3D1A1A', '#2D1A3D', '#3D2D1A',
];

Future<String?> showBackgroundPicker({
  required BuildContext context,
  required String currentColor,
  required ValueChanged<String> onColorSelected,
}) async {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final colors = isDark ? kDarkNoteColors : kNoteColors;

  return showModalBottomSheet<String>(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Note Background',
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w700,
                fontSize: 16,
                color: isDark ? Colors.white : AppTheme.primaryColor,
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: colors.map((hex) {
                final isSelected = hex == currentColor;
                return GestureDetector(
                  onTap: () {
                    onColorSelected(hex);
                    Navigator.pop(ctx, hex);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: hexToColor(hex),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected
                            ? AppTheme.accentColor
                            : Colors.grey.withValues(alpha: 0.3),
                        width: isSelected ? 2.5 : 1,
                      ),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: AppTheme.accentColor.withValues(alpha: 0.4),
                                blurRadius: 8,
                              )
                            ]
                          : null,
                    ),
                    child: isSelected
                        ? const Icon(Icons.check_rounded,
                            size: 20, color: AppTheme.accentColor)
                        : null,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 8),
          ],
        ),
      );
    },
  );
}

Color hexToColor(String hex) {
  final clean = hex.replaceFirst('#', '');
  if (clean.length == 6) {
    return Color(int.parse('FF$clean', radix: 16));
  }
  return Colors.white;
}
