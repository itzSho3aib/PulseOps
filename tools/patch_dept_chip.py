path = r"D:\pulseops-flutter\lib\features\appointments\screens\book_appointment_screen.dart"
with open(path, "r", encoding="utf-8") as f:
    text = f.read()

old_s = """                      selectedColor: AppColors.electricCyan.withValues(alpha: 0.20),
                      labelStyle: TextStyle(
                        color: isSelected ? AppColors.electricCyan : null,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      ),"""

new_s = """                      selectedColor: isDark ? AppColors.electricCyan.withValues(alpha: 0.20) : const Color(0xFF0D9488),
                      backgroundColor: isDark ? const Color(0xFF0F1522) : Colors.white,
                      side: BorderSide(
                        color: isSelected
                            ? (isDark ? AppColors.electricCyan : const Color(0xFF0D9488))
                            : (isDark ? Colors.white12 : const Color(0xFFCBD5E1)),
                      ),
                      labelStyle: TextStyle(
                        color: isSelected
                            ? (isDark ? AppColors.electricCyan : Colors.white)
                            : (isDark ? Colors.white70 : const Color(0xFF1E293B)),
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                      ),"""

if old_s in text:
    text = text.replace(old_s, new_s, 1)
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)
    print("SUCCESS: dept chip replaced")
else:
    print("FAILED to find old_s")
