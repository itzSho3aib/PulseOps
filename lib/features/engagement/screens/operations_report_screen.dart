import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/widgets/pulse_liquid_glass.dart';
import '../models/engagement_models.dart';
import '../providers/engagement_providers.dart';

class OperationsReportScreen extends ConsumerStatefulWidget {
  const OperationsReportScreen({super.key});

  @override
  ConsumerState<OperationsReportScreen> createState() =>
      _OperationsReportScreenState();
}

class _OperationsReportScreenState
    extends ConsumerState<OperationsReportScreen> {
  DateTime _date = DateTime.now();
  bool _exporting = false;

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now().subtract(const Duration(days: 90)),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked == null) return;
    setState(() => _date = picked);
  }

  Future<void> _copyCsv(bool isAr) async {
    setState(() => _exporting = true);
    try {
      final bytes = await ref
          .read(engagementApiProvider)
          .operationsReportCsv(_date);
      final text = String.fromCharCodes(bytes);
      await Clipboard.setData(ClipboardData(text: text));
      if (!mounted) return;
      setState(() => _exporting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'تم نسخ تقرير CSV إلى الحافظة.'
                : 'CSV report copied to the clipboard.',
          ),
        ),
      );
    } on EngagementException catch (error) {
      if (!mounted) return;
      setState(() => _exporting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _exporting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr ? 'تعذر تصدير التقرير.' : 'Unable to export the report.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = isDark ? AppColors.textDarkPrimary : AppColors.textLightPrimary;
    final muted = isDark
        ? AppColors.textDarkSecondary
        : AppColors.textLightSecondary;
    final report = ref.watch(operationsReportProvider(_date));

    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(operationsReportProvider(_date)),
      child: ListView(
        padding: EdgeInsets.symmetric(
          horizontal: MediaQuery.of(context).size.width < 720 ? 16 : 28,
          vertical: 20,
        ),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAr ? 'التقارير التشغيلية' : 'Operational reports',
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.5,
                        color: text,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      isAr
                          ? 'ملخص لحظي للأداء والانتظار والاختناقات — دون أي تشخيص طبي.'
                          : 'Live performance, waiting and bottlenecks — without any medical diagnosis.',
                      style: TextStyle(fontSize: 11.5, color: muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton.icon(
                onPressed: _pickDate,
                icon: const Icon(LucideIcons.calendar, size: 15),
                label: Text(
                  DateFormat('d MMM yyyy', isAr ? 'ar' : 'en').format(_date),
                  style: const TextStyle(fontSize: 11),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: _exporting ? null : () => _copyCsv(isAr),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.teal,
                  foregroundColor: Colors.white,
                  visualDensity: VisualDensity.compact,
                ),
                icon: _exporting
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(LucideIcons.download, size: 15),
                label: Text(isAr ? 'CSV' : 'CSV'),
              ),
            ],
          ),
          const SizedBox(height: 18),
          report.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(48),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (error, _) => PulseLiquidGlass(
              level: GlassLevel.subtle,
              padding: const EdgeInsets.all(18),
              child: Text(
                error is EngagementException
                    ? error.message
                    : (isAr
                          ? 'تعذر إنشاء التقرير التشغيلي.'
                          : 'Unable to generate the operational report.'),
                style: const TextStyle(color: AppColors.error),
              ),
            ),
            data: (data) => _ReportBody(
              report: data,
              isAr: isAr,
              isDark: isDark,
              text: text,
              muted: muted,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportBody extends StatelessWidget {
  final OperationsReport report;
  final bool isAr;
  final bool isDark;
  final Color text;
  final Color muted;

  const _ReportBody({
    required this.report,
    required this.isAr,
    required this.isDark,
    required this.text,
    required this.muted,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth > 780 ? 4 : 2;
            final width = (constraints.maxWidth - (columns - 1) * 10) / columns;
            final tiles = [
              _Kpi(
                label: isAr ? 'إجمالي المواعيد' : 'Total appointments',
                value: '${report.totalAppointments}',
                icon: LucideIcons.calendarCheck,
                color: AppColors.pulseBlue,
              ),
              _Kpi(
                label: isAr ? 'تم تسجيل الحضور' : 'Checked in',
                value: '${report.checkedIn}',
                icon: LucideIcons.userCheck,
                color: AppColors.aqua,
              ),
              _Kpi(
                label: isAr ? 'متوسط الانتظار' : 'Average wait',
                value: '${report.averageWaitMinutes.toStringAsFixed(0)} ${isAr ? 'د' : 'min'}',
                icon: LucideIcons.clock,
                color: AppColors.amber,
              ),
              _Kpi(
                label: isAr ? 'متوسط الاستشارة' : 'Average consult',
                value:
                    '${report.averageConsultationMinutes.toStringAsFixed(0)} ${isAr ? 'د' : 'min'}',
                icon: LucideIcons.stethoscope,
                color: AppColors.pulseTeal,
              ),
              _Kpi(
                label: isAr ? 'الإيراد' : 'Revenue',
                value: '${report.revenue.toStringAsFixed(0)} ${isAr ? 'ج' : 'EGP'}',
                icon: LucideIcons.banknote,
                color: AppColors.emerald,
              ),
              _Kpi(
                label: isAr ? 'الاستردادات' : 'Refunds',
                value: '${report.refunds.toStringAsFixed(0)} ${isAr ? 'ج' : 'EGP'}',
                icon: LucideIcons.rotateCcw,
                color: AppColors.error,
              ),
              _Kpi(
                label: isAr ? 'تقييم الزوار' : 'Visitor rating',
                value: report.ratingsCount == 0
                    ? '—'
                    : '${report.averageRating.toStringAsFixed(1)} / 5',
                icon: LucideIcons.star,
                color: AppColors.amber,
              ),
              _Kpi(
                label: isAr ? 'عدد التقييمات' : 'Ratings',
                value: '${report.ratingsCount}',
                icon: LucideIcons.messageSquare,
                color: AppColors.purple,
              ),
            ];
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: tiles
                  .map((tile) => SizedBox(width: width, child: tile))
                  .toList(),
            );
          },
        ),
        const SizedBox(height: 18),
        if (report.bottlenecks.isNotEmpty)
          PulseLiquidGlass(
            level: GlassLevel.subtle,
            padding: const EdgeInsets.all(15),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  LucideIcons.alertTriangle,
                  size: 18,
                  color: AppColors.amber,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isAr ? 'اختناقات تشغيلية' : 'Operational bottlenecks',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: text,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        isAr
                            ? 'الأقسام التالية لديها كثافة انتظار تحتاج تعزيزًا: ${report.bottlenecks.join('، ')}. هذا مؤشر تشغيلي وليس تشخيصًا طبيًا.'
                            : 'These departments have a high waiting density: ${report.bottlenecks.join(', ')}. This is an operational signal, not a medical diagnosis.',
                        style: TextStyle(fontSize: 10.5, color: muted, height: 1.45),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 18),
        PulseLiquidGlass(
          level: GlassLevel.subtle,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isAr ? 'الأقسام والطاقة' : 'Departments & capacity',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: text,
                ),
              ),
              const SizedBox(height: 10),
              if (report.departments.isEmpty)
                Text(
                  isAr ? 'لا توجد بيانات لهذا اليوم.' : 'No data for this day.',
                  style: TextStyle(fontSize: 11.5, color: muted),
                )
              else
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    headingTextStyle: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: muted,
                    ),
                    dataTextStyle: TextStyle(fontSize: 11, color: text),
                    columnSpacing: 22,
                    columns: [
                      DataColumn(label: Text(isAr ? 'القسم' : 'Department')),
                      DataColumn(label: Text(isAr ? 'الإجمالي' : 'Total')),
                      DataColumn(label: Text(isAr ? 'انتظار' : 'Waiting')),
                      DataColumn(label: Text(isAr ? 'كشف' : 'In consult')),
                      DataColumn(label: Text(isAr ? 'مكتمل' : 'Completed')),
                      DataColumn(label: Text(isAr ? 'ملغي' : 'Cancelled')),
                    ],
                    rows: report.departments
                        .map(
                          (department) => DataRow(
                            cells: [
                              DataCell(Text(department.department)),
                              DataCell(Text('${department.total}')),
                              DataCell(
                                Text(
                                  '${department.waiting}',
                                  style: TextStyle(
                                    color: department.waiting >= 3
                                        ? AppColors.amber
                                        : text,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              DataCell(Text('${department.inConsultation}')),
                              DataCell(Text('${department.completed}')),
                              DataCell(Text('${department.cancelled}')),
                            ],
                          ),
                        )
                        .toList(),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        PulseLiquidGlass(
          level: GlassLevel.subtle,
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Icon(
                LucideIcons.bot,
                size: 18,
                color: AppColors.aqua,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _insight(report, isAr),
                  style: TextStyle(fontSize: 11, color: muted, height: 1.5),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _insight(OperationsReport report, bool isAr) {
    if (report.bottlenecks.isNotEmpty) {
      return isAr
          ? 'اقتراح تشغيلي: أضف مقعد استقبال أو انقل موظفًا إلى ${report.bottlenecks.first} لتقليل زمن الانتظار. لا يتضمن هذا الاقتراح أي توصية طبية.'
          : 'Operational suggestion: add a reception seat or reassign one staff member to ${report.bottlenecks.first} to reduce waiting time. No medical recommendation is included.';
    }
    if (report.averageWaitMinutes > 20) {
      return isAr
          ? 'متوسط الانتظار أعلى من 20 دقيقة. راجع توزيع المواعيد بين الأقسام.'
          : 'Average wait is above 20 minutes. Review slot distribution across departments.';
    }
    return isAr
        ? 'العمليات مستقرة اليوم. استمر في مراقبة الطوابير الحية ورضا المرضى.'
        : 'Operations look stable today. Keep monitoring live queues and patient satisfaction.';
  }
}

class _Kpi extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _Kpi({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = isDark ? AppColors.textDarkPrimary : AppColors.textLightPrimary;
    final muted = isDark
        ? AppColors.textDarkSecondary
        : AppColors.textLightSecondary;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.04) : Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: isDark
              ? Colors.white.withOpacity(0.08)
              : const Color(0xFFE4EDF4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 15, color: color),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: text,
              letterSpacing: -0.4,
            ),
          ),
          Text(
            label,
            style: TextStyle(fontSize: 9.5, color: muted),
          ),
        ],
      ),
    );
  }
}
