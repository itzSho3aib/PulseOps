# 1. Patch main_shell_screen.dart
shell_path = r"D:\pulseops-flutter\lib\features\shell\screens\main_shell_screen.dart"
with open(shell_path, "r", encoding="utf-8") as f:
    shell_text = f.read()

if "import '../../notifications/providers/notifications_provider.dart';" not in shell_text:
    shell_text = "import '../../notifications/providers/notifications_provider.dart';\nimport '../../notifications/widgets/notifications_sheet.dart';\n" + shell_text

# In _DesktopHeader: before Language Switcher (line ~974)
desktop_target = """          // Language Switcher
          InkWell(
            onTap: () => ref.read(localeProvider.notifier).toggleLanguage(),"""

desktop_replacement = """          // Live Notifications Bell
          Consumer(
            builder: (context, ref, _) {
              final unread = ref.watch(notificationsProvider).unreadCount;
              return IconButton(
                onPressed: () => showNotificationsModal(context),
                icon: Badge(
                  isLabelVisible: unread > 0,
                  label: Text('$unread', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                  backgroundColor: AppColors.error,
                  child: Icon(
                    LucideIcons.bell,
                    size: 20,
                    color: isDark ? AppColors.electricCyan : AppColors.pulseBlue,
                  ),
                ),
                tooltip: isAr ? 'مركز الإشعارات' : 'Notifications',
              );
            },
          ),
          const SizedBox(width: 8),

          // Language Switcher
          InkWell(
            onTap: () => ref.read(localeProvider.notifier).toggleLanguage(),"""

if desktop_target in shell_text:
    shell_text = shell_text.replace(desktop_target, desktop_replacement, 1)
    print("SUCCESS: Desktop header notification bell added")
else:
    print("WARNING: desktop_target not found")

# In _MobileHeader: before Language Switcher (line ~1150)
mobile_target = """              if (screenWidth >= 320)
                PulseBounce(
                  child: IconButton(
                    onPressed: () => ref.read(localeProvider.notifier).toggleLanguage(),"""

mobile_replacement = """              PulseBounce(
                child: Consumer(
                  builder: (context, ref, _) {
                    final unread = ref.watch(notificationsProvider).unreadCount;
                    return IconButton(
                      onPressed: () => showNotificationsModal(context),
                      icon: Badge(
                        isLabelVisible: unread > 0,
                        label: Text('$unread', style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold)),
                        backgroundColor: AppColors.error,
                        child: Icon(
                          LucideIcons.bell,
                          size: 18,
                          color: isDark ? AppColors.electricCyan : AppColors.pulseBlue,
                        ),
                      ),
                      tooltip: isAr ? 'مركز الإشعارات' : 'Notifications',
                      padding: const EdgeInsets.all(5),
                      constraints: const BoxConstraints(),
                    );
                  },
                ),
              ),
              if (screenWidth >= 320)
                PulseBounce(
                  child: IconButton(
                    onPressed: () => ref.read(localeProvider.notifier).toggleLanguage(),"""

if mobile_target in shell_text:
    shell_text = shell_text.replace(mobile_target, mobile_replacement, 1)
    print("SUCCESS: Mobile header notification bell added")
else:
    print("WARNING: mobile_target not found")

with open(shell_path, "w", encoding="utf-8") as f:
    f.write(shell_text)


# 2. Patch patient_dashboard_screen.dart
patient_path = r"D:\pulseops-flutter\lib\features\dashboard\screens\patient_dashboard_screen.dart"
with open(patient_path, "r", encoding="utf-8") as f:
    patient_text = f.read()

if "import '../../../core/services/accessibility_service.dart';" not in patient_text:
    patient_text = "import '../../../core/services/accessibility_service.dart';\n" + patient_text

# In _CinematicLuxuryHero: add Audio Reader button right next to countdown pill
card_target = """                    // Countdown Badge & Expand Toggle (or Ready to Book badge when empty)
                    if (activeAppts.isNotEmpty)
                      GestureDetector(
                        onTap: () => setState(() => _isExpanded = !_isExpanded),"""

card_replacement = """                    // Countdown Badge & Expand Toggle (or Ready to Book badge when empty)
                    if (activeAppts.isNotEmpty) ...[
                      // Audio Pass Reader for Accessibility (Visually Impaired)
                      GestureDetector(
                        onTap: () {
                          final first = activeAppts.first;
                          AccessibilityService.announceTicket(
                            context: context,
                            ticketNumber: first.ticketNumber ?? '01',
                            doctorName: first.doctorName,
                            department: first.department,
                            hospitalName: first.hospitalName ?? 'مستشفى النبض',
                            clinicRoom: first.clinicRoom,
                            timeFormatted: DateFormat('hh:mm a', widget.isAr ? 'ar' : 'en').format(first.dateTime),
                            remainingFormatted: countdownStr,
                            statusAr: widget.isAr ? 'الموعد مؤكد وبانتظار موعد الكشف' : 'Confirmed upcoming slot',
                          );
                        },
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: isMobile ? 8 : 12,
                            vertical: isMobile ? 4.5 : 6.5,
                          ),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF0284C7).withOpacity(0.25) : const Color(0xFFE0F2FE),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isDark ? const Color(0xFF38BDF8).withOpacity(0.50) : const Color(0xFF7DD3FC),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                LucideIcons.volume2,
                                size: isMobile ? 12 : 15,
                                color: isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7),
                              ),
                              SizedBox(width: isMobile ? 4 : 6),
                              Text(
                                widget.isAr ? 'استماع 🔊' : 'Audio 🔊',
                                style: TextStyle(
                                  fontSize: isMobile ? 10.5 : 12.5,
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? Colors.white : const Color(0xFF0369A1),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => setState(() => _isExpanded = !_isExpanded),"""

# Also ensure closing bracket for ...[ if needed
card_target_end = """                      )
                    else
                      Container("""

card_replacement_end = """                      ),
                    ] else
                      Container("""

if card_target in patient_text:
    patient_text = patient_text.replace(card_target, card_replacement, 1)
    if card_target_end in patient_text:
        patient_text = patient_text.replace(card_target_end, card_replacement_end, 1)
    print("SUCCESS: patient_dashboard_screen.dart updated with Audio Reader button")
else:
    print("WARNING: card_target not found in patient_dashboard_screen.dart")

with open(patient_path, "w", encoding="utf-8") as f:
    f.write(patient_text)
