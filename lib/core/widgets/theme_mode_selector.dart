import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../constants/app_colors.dart';
import '../theme/theme_provider.dart';

/// Light / Dark / System choice. System follows the phone; the app resolves
/// it once (MaterialApp), so everything else reads Theme.of(context).
class ThemeModeSelector extends ConsumerWidget {
  const ThemeModeSelector({super.key, required this.isAr});
  final bool isAr;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeProvider);
    final cs = Theme.of(context).colorScheme;
    final options = <(ThemeMode, IconData, String)>[
      (ThemeMode.light, LucideIcons.sun, isAr ? 'فاتح' : 'Light'),
      (ThemeMode.dark, LucideIcons.moon, isAr ? 'داكن' : 'Dark'),
      (ThemeMode.system, LucideIcons.smartphone, isAr ? 'النظام' : 'System'),
    ];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: cs.onSurface.withAlpha(14),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          for (final (m, icon, label) in options)
            Expanded(
              child: GestureDetector(
                onTap: () => ref.read(themeModeProvider.notifier).setThemeMode(m),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: mode == m ? AppColors.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icon, size: 14, color: mode == m ? Colors.white : cs.onSurface.withAlpha(150)),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          label,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: mode == m ? FontWeight.w800 : FontWeight.w600,
                            color: mode == m ? Colors.white : cs.onSurface.withAlpha(150),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
