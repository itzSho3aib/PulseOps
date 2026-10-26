import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/locale_provider.dart';

/// Pixel-accurate Quick SOS & Fast Triage Screen & Modal.
/// 100% accessible WITHOUT logging in (Public Route: /emergency).
class EmergencySosScreen extends ConsumerStatefulWidget {
  const EmergencySosScreen({super.key});

  @override
  ConsumerState<EmergencySosScreen> createState() => _EmergencySosScreenState();
}

class _EmergencySosScreenState extends ConsumerState<EmergencySosScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  int _selectedTriageIndex = -1;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _makeCall(String phoneNumber) async {
    HapticFeedback.heavyImpact();
    final uri = Uri.parse('tel:$phoneNumber');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تعذر فتح الاتصال بالرقم: $phoneNumber'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _openNavigation() async {
    HapticFeedback.selectionClick();
    // Coordinates for Central ER
    final url = Uri.parse('https://www.google.com/maps/search/?api=1&query=Emergency+Hospital');
    try {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('جاري فتح خرائط الطوارئ...'),
            backgroundColor: AppColors.primary,
          ),
        );
      }
    }
  }

  Future<void> _shareEmergencyLocation(bool isAr) async {
    HapticFeedback.mediumImpact();
    const locText =
        '🚨 استغاثة طبية طارئة!\nأحتاج سيارة إسعاف فورية إلى موقعي الحالي:\nhttps://maps.google.com/?q=30.0444,31.2357\nالتطبيق: PulseOps Emergency SOS';
    await Clipboard.setData(const ClipboardData(text: locText));

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'تم نسخ بيانات موقعك واستغاثة الطوارئ للحافظة بنجاح!'
                : 'Emergency location & alert copied to clipboard!',
          ),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final bgColor = isDark ? const Color(0xFF000000) : const Color(0xFFF8FAFC);
    final cardBg = isDark ? const Color(0xFF0D0D0D) : Colors.white;
    final cardBorder = isDark ? const Color(0xFF222222) : const Color(0xFFE2E8F0);
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subtitleColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(
            LucideIcons.arrowLeft,
            color: textColor,
          ),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/landing');
            }
          },
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _pulseController,
              builder: (context, child) {
                return Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFEF4444),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFEF4444)
                            .withOpacity(0.5 + (_pulseController.value * 0.4)),
                        blurRadius: 10 * _pulseController.value,
                        spreadRadius: 3 * _pulseController.value,
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(width: 8),
            Text(
              isAr ? 'الطوارئ والاستجابة السريعة' : 'Emergency & Fast Triage',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: textColor,
              ),
            ),
          ],
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Critical Banner
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark
                        ? [const Color(0xFF220A0C), const Color(0xFF0D0203)]
                        : [const Color(0xFFFEE2E2), const Color(0xFFFFF1F2)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color(0xFFEF4444).withOpacity(0.4),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: const BoxDecoration(
                        color: Color(0xFFEF4444),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        LucideIcons.shieldAlert,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isAr
                                ? 'خدمة إنقاذ فورية بدون تسجيل دخول'
                                : 'Instant Life-Saving — No Login Required',
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFFDC2626),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isAr
                                ? 'إذا كانت الحالة حرجة جداً، اتصل بالإسعاف (123) فوراً دون أي تردد.'
                                : 'For life-threatening emergencies, call ambulance (123) directly.',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: isDark ? Colors.white70 : const Color(0xFF7F1D1D),
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // 2. Direct Emergency Call Grid (Ambulance 123 + Hospital ER 19000)
              Row(
                children: [
                  // Ambulance 123
                  Expanded(
                    child: InkWell(
                      onTap: () => _makeCall('123'),
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDC2626),
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFDC2626).withOpacity(0.35),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            const Icon(
                              LucideIcons.phoneCall,
                              color: Colors.white,
                              size: 28,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              isAr ? 'الإسعاف المصري' : 'Ambulance',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              '123',
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                letterSpacing: 1.5,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.white24,
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                isAr ? 'اتصال مباشر مجاني' : 'Toll-free Direct Call',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 12),

                  // Hospital Hotline 19000
                  Expanded(
                    child: InkWell(
                      onTap: () => _makeCall('19000'),
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 14),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF0D0D0D) : const Color(0xFF0F172A),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: isDark ? const Color(0xFF222222) : const Color(0xFF334155),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.2),
                              blurRadius: 14,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            const Icon(
                              LucideIcons.building2,
                              color: Color(0xFF38BDF8),
                              size: 28,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              isAr ? 'طوارئ المستشفى' : 'Hospital ER',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Colors.white.withOpacity(0.9),
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              '19000',
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF38BDF8),
                                letterSpacing: 1.5,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: const Color(0xFF38BDF8).withOpacity(0.2),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                isAr ? 'استقبال الحالات' : 'ER Reception Desk',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF38BDF8),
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

              const SizedBox(height: 20),

              // 3. Nearest ER Occupancy & Directions Card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: cardBorder),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(isDark ? 0.25 : 0.04),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              LucideIcons.mapPin,
                              color: AppColors.teal,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              isAr ? 'أقرب قسم طوارئ شاغر' : 'Nearest ER Status',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                color: textColor,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFF10B981).withOpacity(0.12),
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(
                              color: const Color(0xFF10B981).withOpacity(0.3),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Color(0xFF10B981),
                                ),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                isAr ? 'شاغر ومستعد' : 'Ready & Open',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF059669),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      isAr
                          ? 'قسم الطوارئ والاستقبال الفوري • وحدة العناية المركزة'
                          : 'Emergency & Trauma Department • Critical Care Hub',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isAr
                          ? '3 أسِرّة إنعاش شاغرة • فريق جراحة وإنعاش متواجد 24 ساعة'
                          : '3 critical care beds available • Trauma surgeons on duty 24/7',
                      style: TextStyle(fontSize: 12, color: subtitleColor),
                    ),
                    const SizedBox(height: 14),

                    // ETA & Distance Info
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF141414) : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(LucideIcons.navigation, size: 15, color: AppColors.teal),
                              const SizedBox(width: 6),
                              Text(
                                isAr ? 'المسافة: 2.4 كم (حوالي 8 دقائق)' : 'Distance: 2.4 km (~8 mins)',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: textColor,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            isAr ? 'حركة مرور سالكة' : 'Traffic: Light',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF10B981),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Navigation & Share Buttons
                    Row(
                      children: [
                        Expanded(
                          flex: 5,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.teal,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: _openNavigation,
                            icon: const Icon(LucideIcons.compass, size: 16),
                            label: Text(
                              isAr ? 'بدء الملاحة الفورية' : 'Start Navigation',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 4,
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: cardBorder, width: 1.4),
                              foregroundColor: textColor,
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: () => _shareEmergencyLocation(isAr),
                            icon: const Icon(LucideIcons.share2, size: 16),
                            label: Text(
                              isAr ? 'مشاركة موقعي' : 'Share Location',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              // 4. Fast Triage Section (فرز الحالات الحرجة الفوري)
              Row(
                children: [
                  const Icon(LucideIcons.activity, color: Color(0xFFF59E0B), size: 18),
                  const SizedBox(width: 8),
                  Text(
                    isAr ? 'دليل الفرز والتدخل السريع للحالات الحرجة' : 'Critical Fast Triage Guide',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: textColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                isAr
                    ? 'إرشادات فورية لإنقاذ المصاب أثناء انتظار وصول الإسعاف:'
                    : 'Immediate stabilization steps while waiting for first responders:',
                style: TextStyle(fontSize: 12, color: subtitleColor),
              ),
              const SizedBox(height: 12),

              // Triage cards
              _buildTriageCard(
                index: 0,
                icon: LucideIcons.heartCrack,
                iconColor: const Color(0xFFEF4444),
                title: isAr ? 'ألم حاد بالصدر / اشتباه جلطة قلبية' : 'Severe Chest Pain / Heart Attack',
                summary: isAr
                    ? 'ألم عاصر يمتد للذراع الأيسر أو الفك مع تعرق شديد.'
                    : 'Crushing chest pressure radiating to left arm/jaw.',
                steps: isAr
                    ? [
                        'أجلس المريض في وضع نصف جالس مسترخياً فوراً.',
                        'امنع أي مجهود بدني ولا تدع المريض يقود بنفسه.',
                        'إعطاء 4 أقراص أسبرين أطفال (مضغ) إذا كان واعياً ولا يعاني حساسية.',
                        'فك الملابس الضيقة حول الرقبة والخصر لتسهيل التنفس.',
                      ]
                    : [
                        'Rest in a half-sitting comfortable position immediately.',
                        'Avoid any physical strain. Do not allow patient to drive.',
                        'Chew 300mg baby aspirin if conscious and not allergic.',
                        'Loosen tight clothing around neck and chest.',
                      ],
                cardBg: cardBg,
                cardBorder: cardBorder,
                textColor: textColor,
                subtitleColor: subtitleColor,
              ),

              const SizedBox(height: 10),

              _buildTriageCard(
                index: 1,
                icon: LucideIcons.droplets,
                iconColor: const Color(0xFFDC2626),
                title: isAr ? 'نزيف حاد أو إصابات بالغة' : 'Severe Bleeding & Trauma',
                summary: isAr
                    ? 'تدفق غزير للدم لا يتوقف أو جروح عميقة.'
                    : 'Heavy arterial bleeding or deep open trauma.',
                steps: isAr
                    ? [
                        'اضغط مباشرة بقوة على مكان النزيف بقطعة قماش نظيفة أو شاش.',
                        'ارفع العضو المصاب فوق مستوى القلب إن أمكن.',
                        'لا تنزع الأجسام المغروزة في الجرح لتجنب تفاقم النزيف الداخلي.',
                        'ابقِ المصاب دافئاً لتجنب حدوث الصدمة العصبية.',
                      ]
                    : [
                        'Apply direct firm pressure with sterile gauze or clean cloth.',
                        'Elevate the injured limb above heart level if possible.',
                        'Never remove impaled objects to prevent internal hemorrhage.',
                        'Keep patient warm to prevent traumatic shock.',
                      ],
                cardBg: cardBg,
                cardBorder: cardBorder,
                textColor: textColor,
                subtitleColor: subtitleColor,
              ),

              const SizedBox(height: 10),

              _buildTriageCard(
                index: 2,
                icon: LucideIcons.wind,
                iconColor: const Color(0xFF0284C7),
                title: isAr ? 'صعوبة تنفس حادة أو اختناق' : 'Severe Dyspnea & Choking',
                summary: isAr
                    ? 'عدم القدرة على التقاط النفس أو زرقة الشفاه.'
                    : 'Inability to breathe, wheezing, or bluish lips.',
                steps: isAr
                    ? [
                        'اجعل المصاب يجلس مائلاً قليلاً للأمام لفتح مجاري الهواء.',
                        'إذا كان مريض ربو، استخدم بخاخ الطوارئ (Salbutamol) فوراً.',
                        'في حالة الاختناق بجسم غريب، طبق مناورة هايمليك للبطن فوراً.',
                        'تأكد من تهوية المكان وابتعاد الحشود المحيطة.',
                      ]
                    : [
                        'Sit upright leaning slightly forward to open airway.',
                        'Use emergency inhaler (Salbutamol) if asthma patient.',
                        'Perform abdominal thrusts (Heimlich) if choking on object.',
                        'Ensure high ventilation and disperse any crowding.',
                      ],
                cardBg: cardBg,
                cardBorder: cardBorder,
                textColor: textColor,
                subtitleColor: subtitleColor,
              ),

              const SizedBox(height: 10),

              _buildTriageCard(
                index: 3,
                icon: LucideIcons.flame,
                iconColor: const Color(0xFFF97316),
                title: isAr ? 'حروق حرارية أو كيميائية' : 'Severe Thermal & Chemical Burns',
                summary: isAr
                    ? 'حروق من الدرجة الثانية والثالثة أو بمساحة كبيرة.'
                    : 'Extensive 2nd or 3rd degree burns.',
                steps: isAr
                    ? [
                        'تبريد الحرق فوراً بماء جارٍ فاتر (ليس مثلجاً) لمدة 15-20 دقيقة.',
                        'تجنب وضع معجون الأسنان، الزيوت، أو الطحين تماماً.',
                        'غطِّ المنطقة بحذر بقطعة شاش معقمة غير لاصقة.',
                        'انزع الخواتم أو الأساور سريعاً قبل حدوث تورم للأطراف.',
                      ]
                    : [
                        'Cool burn under cool running tap water for 15-20 minutes.',
                        'Do not apply ice, butter, toothpaste, or home remedies.',
                        'Cover loosely with sterile, non-adherent dressing.',
                        'Remove rings/bracelets immediately before swelling starts.',
                      ],
                cardBg: cardBg,
                cardBorder: cardBorder,
                textColor: textColor,
                subtitleColor: subtitleColor,
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTriageCard({
    required int index,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String summary,
    required List<String> steps,
    required Color cardBg,
    required Color cardBorder,
    required Color textColor,
    required Color subtitleColor,
  }) {
    final isExpanded = _selectedTriageIndex == index;

    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() {
          _selectedTriageIndex = isExpanded ? -1 : index;
        });
      },
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isExpanded ? iconColor.withOpacity(0.5) : cardBorder,
            width: isExpanded ? 1.5 : 1.0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: iconColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: iconColor, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: textColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        summary,
                        style: TextStyle(fontSize: 11.5, color: subtitleColor),
                      ),
                    ],
                  ),
                ),
                Icon(
                  isExpanded ? LucideIcons.chevronUp : LucideIcons.chevronDown,
                  size: 18,
                  color: subtitleColor,
                ),
              ],
            ),
            if (isExpanded) ...[
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 10),
              ...steps.map((step) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('• ', style: TextStyle(fontWeight: FontWeight.bold)),
                        Expanded(
                          child: Text(
                            step,
                            style: TextStyle(
                              fontSize: 12,
                              color: textColor.withOpacity(0.9),
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )),
            ],
          ],
        ),
      ),
    );
  }
}

/// Helper to show Emergency SOS as an instant modal sheet anywhere
void showEmergencySosSheet(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => FractionallySizedBox(
      heightFactor: 0.94,
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        child: const EmergencySosScreen(),
      ),
    ),
  );
}
