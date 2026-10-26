import re

path = r"D:\pulseops-flutter\lib\features\appointments\screens\book_appointment_screen.dart"
with open(path, "r", encoding="utf-8") as f:
    text = f.read()

# 1. Update ChoiceChip for departments
old_dept_chip = """                    return Padding(
                    padding: const EdgeInsets.only(left: 10),
                    child: ChoiceChip(
                      label: Text(dept.localizedName(isAr)),
                      selected: isSelected,
                      onSelected: (val) {
                        if (val) {
                          setState(() {
                            _selectedDepartmentIndex = idx;
                            _selectedDoctorIndex = 0;
                          });
                        }
                      },
                      selectedColor: AppColors.electricCyan.withValues(alpha: 0.20),
                      labelStyle: TextStyle(
                        color: isSelected ? AppColors.electricCyan : null,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  );"""

new_dept_chip = """                    return Padding(
                    padding: const EdgeInsets.only(left: 10),
                    child: ChoiceChip(
                      label: Text(dept.localizedName(isAr)),
                      selected: isSelected,
                      onSelected: (val) {
                        if (val) {
                          setState(() {
                            _selectedDepartmentIndex = idx;
                            _selectedDoctorIndex = 0;
                          });
                        }
                      },
                      selectedColor: isDark ? AppColors.electricCyan.withValues(alpha: 0.20) : const Color(0xFF0D9488),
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
                      ),
                    ),
                  );"""

# 2. Update Time Slot ChoiceChip
old_slot_chip = """                      return ChoiceChip(
                        label: Text(slot),
                        selected: isSelected,
                        onSelected: (val) {
                          if (val) setState(() => _selectedSlot = slot);
                        },
                        selectedColor: AppColors.electricCyan.withValues(alpha: 0.20),
                        labelStyle: TextStyle(
                          color: isSelected ? AppColors.electricCyan : null,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                      );"""

new_slot_chip = """                      return ChoiceChip(
                        label: Text(slot),
                        selected: isSelected,
                        onSelected: (val) {
                          if (val) setState(() => _selectedSlot = slot);
                        },
                        selectedColor: isDark ? AppColors.electricCyan.withValues(alpha: 0.20) : const Color(0xFF0D9488),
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
                        ),
                      );"""

# 3. Update _HospitalSelectCard
old_hosp_card = """class _HospitalSelectCard extends StatelessWidget {
  final HospitalModel hospital;
  final bool isSelected;
  final bool isAr;
  final bool isDark;
  final VoidCallback onTap;

  const _HospitalSelectCard({
    required this.hospital,
    required this.isSelected,
    required this.isAr,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.electricCyan.withValues(alpha: isDark ? 0.15 : 0.10)
              : (isDark ? AppColors.darkCard : AppColors.lightCardHover),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? AppColors.electricCyan
                : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.electricCyan.withValues(alpha: 0.20),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  LucideIcons.building2,
                  size: 16,
                  color: isSelected ? AppColors.electricCyan : Colors.grey,
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.midnight.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    hospital.code,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.bold,
                      fontSize: 10,
                      color: AppColors.electricCyan,
                    ),
                  ),
                ),
                const Spacer(),
                if (isSelected)
                  const Icon(LucideIcons.checkCircle, size: 16, color: AppColors.electricCyan),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              hospital.localizedName(isAr),
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: isSelected ? AppColors.electricCyan : null,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              '${hospital.localizedCity(isAr)} • ${hospital.activeClinics} ${isAr ? 'عيادة' : 'clinics'}',
              style: const TextStyle(fontSize: 11, color: Colors.grey),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}"""

new_hosp_card = """class _HospitalSelectCard extends StatelessWidget {
  final HospitalModel hospital;
  final bool isSelected;
  final bool isAr;
  final bool isDark;
  final VoidCallback onTap;

  const _HospitalSelectCard({
    required this.hospital,
    required this.isSelected,
    required this.isAr,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark ? AppColors.electricCyan.withValues(alpha: 0.15) : const Color(0xFFF0FDFA))
              : (isDark ? AppColors.darkCard : Colors.white),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? (isDark ? AppColors.electricCyan : const Color(0xFF0D9488))
                : (isDark ? AppColors.darkBorder : const Color(0xFFCBD5E1)),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? (isDark ? AppColors.electricCyan.withValues(alpha: 0.20) : const Color(0x220D9488))
                  : (isDark ? Colors.black.withOpacity(0.2) : const Color(0x0A0F172A)),
              blurRadius: isSelected ? 10 : 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  LucideIcons.building2,
                  size: 16,
                  color: isSelected
                      ? (isDark ? AppColors.electricCyan : const Color(0xFF0D9488))
                      : (isDark ? Colors.grey : const Color(0xFF64748B)),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.midnight.withOpacity(0.3) : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: isDark ? AppColors.electricCyan.withOpacity(0.3) : const Color(0xFFE2E8F0),
                    ),
                  ),
                  child: Text(
                    hospital.code,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.bold,
                      fontSize: 10,
                      color: isDark ? AppColors.electricCyan : const Color(0xFF0D9488),
                    ),
                  ),
                ),
                const Spacer(),
                if (isSelected)
                  Icon(
                    LucideIcons.checkCircle,
                    size: 16,
                    color: isDark ? AppColors.electricCyan : const Color(0xFF0D9488),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              hospital.localizedName(isAr),
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: isDark
                    ? (isSelected ? AppColors.electricCyan : Colors.white)
                    : const Color(0xFF0F172A),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              '${hospital.localizedCity(isAr)} • ${hospital.activeClinics} ${isAr ? 'عيادة' : 'clinics'}',
              style: TextStyle(
                fontSize: 11,
                color: isDark ? Colors.white60 : const Color(0xFF64748B),
                fontWeight: FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}"""

# Apply replacements
def normalize(s):
    return s.replace("\r\n", "\n")

norm_text = normalize(text)
if normalize(old_dept_chip) in norm_text:
    norm_text = norm_text.replace(normalize(old_dept_chip), normalize(new_dept_chip))
    print("Dept chip replaced")
else:
    print("Warning: old_dept_chip not found")

if normalize(old_slot_chip) in norm_text:
    norm_text = norm_text.replace(normalize(old_slot_chip), normalize(new_slot_chip))
    print("Slot chip replaced")
else:
    print("Warning: old_slot_chip not found")

if normalize(old_hosp_card) in norm_text:
    norm_text = norm_text.replace(normalize(old_hosp_card), normalize(new_hosp_card))
    print("Hospital card replaced")
else:
    print("Warning: old_hosp_card not found")

with open(path, "w", encoding="utf-8") as f:
    f.write(norm_text)

print("Saved updated book_appointment_screen.dart")
