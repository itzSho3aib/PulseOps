import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Clean, professional medical avatar badge for doctors.
/// Replaces all fake internet stock photos with a unified, high-DPI clinical badge.
class PulseDoctorAvatar extends StatelessWidget {
  final String name;
  final double size;
  final bool isDark;
  final Color? borderColor;

  const PulseDoctorAvatar({
    super.key,
    required this.name,
    this.size = 50,
    this.isDark = false,
    this.borderColor,
  });

  String _getInitials(String rawName) {
    final clean = rawName.trim();
    if (clean.isEmpty) return 'Dr';
    final parts = clean.split(' ').where((p) => p.trim().isNotEmpty).toList();
    if (parts.isEmpty) return 'Dr';

    if (parts.first.startsWith('د.') || parts.first.startsWith('د/')) {
      if (parts.length > 1) {
        return 'د. ${parts[1].characters.first}';
      }
      return 'د.';
    }
    if (parts.first.toLowerCase().startsWith('dr')) {
      if (parts.length > 1) {
        return 'Dr.${parts[1].characters.first.toUpperCase()}';
      }
      return 'Dr';
    }
    if (parts.length >= 2) {
      return '${parts[0].characters.first}${parts[1].characters.first}';
    }
    return parts.first.characters.first;
  }

  @override
  Widget build(BuildContext context) {
    final initials = _getInitials(name);
    final border = borderColor ?? (isDark ? const Color(0xFF0FA3A3).withOpacity(0.4) : const Color(0xFFBAE6FD));

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [Color(0xFF0E3A4E), Color(0xFF071F2C)]
              : const [Color(0xFFE0F7FA), Color(0xFFB2EBF2)],
        ),
        border: Border.all(
          color: border,
          width: 1.6,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.25 : 0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              LucideIcons.stethoscope,
              size: size * 0.38,
              color: const Color(0xFF0E9AA6),
            ),
            const SizedBox(height: 1),
            Text(
              initials,
              style: TextStyle(
                fontSize: size * 0.22,
                fontWeight: FontWeight.w800,
                color: isDark ? Colors.white : const Color(0xFF0B2848),
                letterSpacing: -0.2,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
