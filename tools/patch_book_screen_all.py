path = r"D:\pulseops-flutter\lib\features\appointments\screens\book_appointment_screen.dart"
with open(path, "r", encoding="utf-8") as f:
    text = f.read()

# 1. Dept choice chip
dept_old = """                    return Padding(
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

dept_new = """                    return Padding(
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

# 2. Doctor Card
doc_old = """                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.electricCyan.withValues(alpha: 0.12)
                                : (isDark ? AppColors.darkCard : AppColors.lightCardHover),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.electricCyan
                                  : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
                              width: isSelected ? 2 : 1,
                            ),
                          ),"""

doc_new = """                          decoration: BoxDecoration(
                            color: isSelected
                                ? (isDark ? AppColors.electricCyan.withValues(alpha: 0.12) : const Color(0xFFF0FDFA))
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
                                    : (isDark ? Colors.black.withValues(alpha: 0.2) : const Color(0x0A0F172A)),
                                blurRadius: isSelected ? 8 : 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),"""

doc_text_old = """                                    Text(
                                      doc.localizedName(isAr),
                                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),"""

doc_text_new = """                                    Text(
                                      doc.localizedName(isAr),
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.bold,
                                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),"""

doc_fee_old = """                                        Text(
                                          '${doc.fee.toInt()} EGP',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.electricCyan,
                                          ),
                                        ),"""

doc_fee_new = """                                        Text(
                                          '${doc.fee.toInt()} EGP',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            color: isDark ? AppColors.electricCyan : const Color(0xFF0D9488),
                                          ),
                                        ),"""

# 3. Date Picker
date_old = """                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.pulseBlue
                                  : (isDark ? AppColors.darkCard : AppColors.lightCardHover),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.electricCyan
                                    : (isTodayExpired
                                        ? AppColors.amber.withValues(alpha: 0.5)
                                        : (isDark ? AppColors.darkBorder : AppColors.lightBorder)),
                              ),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  dayName,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: isSelected ? Colors.white70 : Colors.grey,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  dayNum,
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: isSelected ? Colors.white : null,
                                  ),
                                ),"""

date_new = """                            decoration: BoxDecoration(
                              color: isSelected
                                  ? (isDark ? AppColors.pulseBlue : const Color(0xFF0D9488))
                                  : (isDark ? AppColors.darkCard : Colors.white),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isSelected
                                    ? (isDark ? AppColors.electricCyan : const Color(0xFF0D9488))
                                    : (isTodayExpired
                                        ? AppColors.amber.withValues(alpha: 0.5)
                                        : (isDark ? AppColors.darkBorder : const Color(0xFFCBD5E1))),
                              ),
                              boxShadow: isSelected
                                  ? [
                                      BoxShadow(
                                        color: isDark
                                            ? AppColors.electricCyan.withValues(alpha: 0.25)
                                            : const Color(0x330D9488),
                                        blurRadius: 8,
                                        offset: const Offset(0, 3),
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  dayName,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: isSelected
                                        ? Colors.white
                                        : (isDark ? Colors.white60 : const Color(0xFF64748B)),
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  dayNum,
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: isSelected
                                        ? Colors.white
                                        : (isDark ? Colors.white : const Color(0xFF0F172A)),
                                  ),
                                ),"""

def norm(s):
    return s.replace("\r\n", "\n")

norm_t = norm(text)

count = 0
for o, n, desc in [(dept_old, dept_new, "dept_chip"),
                   (doc_old, doc_new, "doc_card"),
                   (doc_text_old, doc_text_new, "doc_text"),
                   (doc_fee_old, doc_fee_new, "doc_fee"),
                   (date_old, date_new, "date_picker")]:
    if norm(o) in norm_t:
        norm_t = norm_t.replace(norm(o), norm(n), 1)
        print(f"Applied: {desc}")
        count += 1
    else:
        print(f"FAILED to find: {desc}")

with open(path, "w", encoding="utf-8") as f:
    f.write(norm_t)

print(f"Total replacements: {count}/5")
