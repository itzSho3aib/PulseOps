import 'package:flutter/material.dart';
import '../../../core/widgets/dock_inset.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/pulse_badge.dart';
import '../../../core/widgets/pulse_liquid_glass.dart';
import '../../engagement/providers/engagement_providers.dart';
import '../../engagement/widgets/vitals_dialog.dart';
import '../../queue/providers/live_queue_provider.dart';

/// Nurse triage desk.
///
/// Nurses need a workspace of their own, not a duplicate of the queue board.
/// This screen lists every active queue patient together with their recorded
/// vitals and lets the nurse record or update them before the doctor calls the
/// patient in. Queue actions remain available for the waiting room workflow.
class NurseDashboardScreen extends ConsumerStatefulWidget {
  const NurseDashboardScreen({super.key});

  @override
  ConsumerState<NurseDashboardScreen> createState() =>
      _NurseDashboardScreenState();
}

class _NurseDashboardScreenState extends ConsumerState<NurseDashboardScreen> {
  String? _departmentId;
  String? _busyEntryId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final queue = ref.read(liveQueueProvider.notifier);
      queue.refresh();
      queue.startAutoRefresh();
    });
  }

  Future<void> _recordVitals(LiveQueueEntry entry, bool isAr) async {
    final appointmentId = entry.appointmentId;
    if (appointmentId == null || appointmentId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'هذه التذكرة غير مرتبطة بموعد، لذلك لا يمكن تسجيل علامات حيوية لها.'
                : 'This ticket is not linked to an appointment, so vitals cannot be recorded.',
          ),
        ),
      );
      return;
    }
    final saved = await showVitalsDialog(
      context,
      ref,
      appointmentId: appointmentId,
      patientName: entry.patientName,
    );
    if (!saved || !mounted) return;
    ref.invalidate(vitalsProvider(appointmentId));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isAr
              ? 'تم حفظ العلامات الحيوية وإتاحتها للطبيب.'
              : 'Vitals saved and shared with the doctor.',
        ),
        backgroundColor: AppColors.emerald,
      ),
    );
  }

  Future<void> _runQueueAction(
    LiveQueueEntry entry,
    String action,
    bool isAr,
  ) async {
    setState(() => _busyEntryId = entry.id);
    final error = await ref
        .read(liveQueueProvider.notifier)
        .performAction(entry.id, action);
    if (!mounted) return;
    setState(() => _busyEntryId = null);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          error ??
              (isAr
                  ? 'تم تحديث حالة التذكرة ${entry.ticketNumber}.'
                  : 'Ticket ${entry.ticketNumber} updated.'),
        ),
        backgroundColor: error == null ? AppColors.emerald : AppColors.error,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final queue = ref.watch(liveQueueProvider);
    final text = isDark
        ? AppColors.textDarkPrimary
        : AppColors.textLightPrimary;
    final muted = isDark
        ? AppColors.textDarkSecondary
        : AppColors.textLightSecondary;

    final active = queue.entries
        .where((entry) => entry.isActive)
        .where(
          (entry) =>
              _departmentId == null || entry.departmentId == _departmentId,
        )
        .toList();
    final waiting = queue.entries
        .where((entry) => entry.status == 'WAITING')
        .length;
    final called = queue.entries
        .where((entry) => entry.status == 'CALLED')
        .length;
    final inService = queue.entries
        .where((entry) => entry.status == 'IN_SERVICE')
        .length;

    return LiquidGlassBackground(
      child: RefreshIndicator(
        onRefresh: () => ref.read(liveQueueProvider.notifier).refresh(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(
            horizontal: context.isMobile ? 16 : 28,
            vertical: context.isMobile ? 20 : 28,
          ).copyWith(bottom: (context.isMobile ? 20 : 28) + dockInset(context)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _header(
                context,
                isAr,
                queue,
                waiting,
                called,
                inService,
                muted,
                text,
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _kpi(
                    isAr ? 'في الانتظار' : 'Waiting',
                    '$waiting',
                    AppColors.amber,
                    LucideIcons.hourglass,
                  ),
                  _kpi(
                    isAr ? 'تم النداء' : 'Called',
                    '$called',
                    AppColors.electricCyan,
                    LucideIcons.bellRing,
                  ),
                  _kpi(
                    isAr ? 'داخل الخدمة' : 'In service',
                    '$inService',
                    AppColors.emerald,
                    LucideIcons.stethoscope,
                  ),
                  _kpi(
                    isAr ? 'إجمالي الطابور' : 'Total in queue',
                    '${queue.entries.where((e) => e.isActive).length}',
                    AppColors.pulseBlue,
                    LucideIcons.users,
                  ),
                ],
              ),
              if (queue.departments.length > 1) ...[
                const SizedBox(height: 14),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 6),
                        child: ChoiceChip(
                          label: Text(isAr ? 'كل الأقسام' : 'All departments'),
                          selected: _departmentId == null,
                          onSelected: (_) =>
                              setState(() => _departmentId = null),
                        ),
                      ),
                      ...queue.departments.map(
                        (department) => Padding(
                          padding: const EdgeInsetsDirectional.only(end: 6),
                          child: ChoiceChip(
                            label: Text(department.name),
                            selected: _departmentId == department.id,
                            onSelected: (_) => setState(
                              () => _departmentId =
                                  _departmentId == department.id
                                  ? null
                                  : department.id,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              if (queue.error != null && queue.entries.isEmpty)
                _errorBanner(
                  isAr,
                  queue.error!,
                  () => ref.read(liveQueueProvider.notifier).refresh(),
                )
              else if (queue.isLoading && queue.entries.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 80),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (active.isEmpty)
                _emptyState(isAr, text, muted)
              else
                ...active.map(
                  (entry) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _triageCard(entry, isAr, text, muted),
                  ),
                ),
              const SizedBox(height: 10),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton.icon(
                  onPressed: () => context.push('/queue-board'),
                  icon: const Icon(LucideIcons.listOrdered, size: 16),
                  label: Text(
                    isAr ? 'فتح لوحة الطوابير الكاملة' : 'Open the full queue board',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(
    BuildContext context,
    bool isAr,
    LiveQueueState queue,
    int waiting,
    int called,
    int inService,
    Color muted,
    Color text,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isAr ? 'مكتب التمريض والعلامات الحيوية' : 'Triage & vitals desk',
                style: TextStyle(
                  fontSize: context.isMobile ? 23 : 29,
                  fontWeight: FontWeight.w700,
                  color: text,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                isAr
                    ? 'سجّل العلامات الحيوية لكل مريض قبل نداء الطبيب، وتابع الطابور من نفس المكان.'
                    : 'Record vitals before the doctor calls each patient, and keep the waiting room moving.',
                style: TextStyle(fontSize: 12.5, color: muted),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  PulseBadge(
                    label: isAr
                        ? '$waiting انتظار • $called نداء • $inService خدمة'
                        : '$waiting waiting • $called called • $inService in service',
                    variant: PulseBadgeVariant.cyan,
                    icon: LucideIcons.listOrdered,
                  ),
                  if (queue.lastUpdated != null)
                    PulseBadge(
                      label: isAr
                          ? 'آخر تحديث ${DateFormat('HH:mm:ss').format(queue.lastUpdated!)}'
                          : 'Updated ${DateFormat('HH:mm:ss').format(queue.lastUpdated!)}',
                      variant: PulseBadgeVariant.neutral,
                    ),
                  ActionChip(
                    avatar: const Icon(
                      LucideIcons.badgePercent,
                      size: 15,
                      color: AppColors.emerald,
                    ),
                    label: Text(
                      isAr
                          ? 'احجز كشفك بخصم التمريض 50%'
                          : 'Book check-up • 50% staff off',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    onPressed: () => context.push('/book?self=1'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        IconButton.filledTonal(
          tooltip: isAr ? 'تحديث الطابور' : 'Refresh queue',
          onPressed: queue.isLoading
              ? null
              : () => ref.read(liveQueueProvider.notifier).refresh(),
          icon: queue.isLoading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(LucideIcons.refreshCw, size: 19),
        ),
      ],
    );
  }

  Widget _kpi(String label, String value, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color.withAlpha(18),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withAlpha(55)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 7),
          Text(label, style: const TextStyle(fontSize: 11.5)),
          const SizedBox(width: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _triageCard(
    LiveQueueEntry entry,
    bool isAr,
    Color text,
    Color muted,
  ) {
    final statusColor = _statusColor(entry.status);
    final isBusy = _busyEntryId == entry.id;

    return PulseLiquidGlass(
      level: GlassLevel.subtle,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: statusColor.withAlpha(24),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: statusColor.withAlpha(65)),
                ),
                child: Text(
                  entry.ticketNumber,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            entry.patientName.isEmpty
                                ? (isAr ? 'مريض' : 'Patient')
                                : entry.patientName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: text,
                            ),
                          ),
                        ),
                        PulseBadge(
                          label: _statusLabel(entry.status, isAr),
                          variant: _statusVariant(entry.status),
                          fontSize: 9.5,
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${entry.departmentName.isEmpty ? '—' : entry.departmentName} • '
                      '${entry.doctorName.isEmpty ? (isAr ? 'طبيب غير محدد' : 'Unassigned doctor') : entry.doctorName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 10.5, color: muted),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Icon(LucideIcons.clock, size: 11, color: muted),
                        const SizedBox(width: 4),
                        Text(
                          isAr
                              ? 'انتظار ${entry.waitedMinutes} دقيقة'
                              : 'Waiting ${entry.waitedMinutes} min',
                          style: TextStyle(fontSize: 10, color: muted),
                        ),
                        if (entry.arrivalTime != null) ...[
                          const SizedBox(width: 10),
                          Icon(LucideIcons.logIn, size: 11, color: muted),
                          const SizedBox(width: 4),
                          Text(
                            DateFormat('HH:mm').format(
                              entry.arrivalTime!.toLocal(),
                            ),
                            style: TextStyle(fontSize: 10, color: muted),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _vitalsRow(entry, isAr, muted),
          if (isBusy)
            const Padding(
              padding: EdgeInsets.only(top: 10),
              child: LinearProgressIndicator(minHeight: 2),
            )
          else
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (entry.status == 'WAITING')
                    _queueAction(
                      isAr ? 'نداء المريض' : 'Call patient',
                      LucideIcons.megaphone,
                      AppColors.electricCyan,
                      () => _runQueueAction(entry, 'call', isAr),
                    ),
                  if (entry.status == 'CALLED')
                    _queueAction(
                      isAr ? 'بدء الخدمة' : 'Start service',
                      LucideIcons.play,
                      AppColors.emerald,
                      () => _runQueueAction(entry, 'start', isAr),
                    ),
                  if (entry.status == 'IN_SERVICE')
                    _queueAction(
                      isAr ? 'إنهاء الزيارة' : 'Complete visit',
                      LucideIcons.checkCircle2,
                      AppColors.emerald,
                      () => _runQueueAction(entry, 'complete', isAr),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _vitalsRow(LiveQueueEntry entry, bool isAr, Color muted) {
    final appointmentId = entry.appointmentId;
    if (appointmentId == null || appointmentId.isEmpty) {
      return Row(
        children: [
          const Icon(
            LucideIcons.alertCircle,
            size: 14,
            color: AppColors.amber,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              isAr
                  ? 'لا يوجد موعد مرتبط لهذه التذكرة — سجّل العلامات من ملف المريض.'
                  : 'No linked appointment — record vitals from the patient record.',
              style: TextStyle(fontSize: 10.5, color: muted),
            ),
          ),
        ],
      );
    }

    return Consumer(
      builder: (context, ref, _) {
        final async = ref.watch(vitalsProvider(appointmentId));
        return async.when(
          loading: () => Row(
            children: [
              const SizedBox(
                width: 12,
                height: 12,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: 7),
              Text(
                isAr ? 'جارٍ تحميل العلامات الحيوية…' : 'Loading vitals…',
                style: TextStyle(fontSize: 10.5, color: muted),
              ),
            ],
          ),
          error: (_, _) => Row(
            children: [
              const Icon(
                LucideIcons.heartPulse,
                size: 14,
                color: AppColors.error,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  isAr
                      ? 'تعذر تحميل العلامات الحيوية.'
                      : 'Unable to load vitals.',
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.error,
                  ),
                ),
              ),
              OutlinedButton(
                onPressed: () => _recordVitals(entry, isAr),
                child: Text(
                  isAr ? 'تسجيل' : 'Record',
                  style: const TextStyle(fontSize: 10.5),
                ),
              ),
            ],
          ),
          data: (vitals) {
            final latest = vitals.isEmpty ? null : vitals.first;
            final recorded = latest != null;
            final bp = latest?.bloodPressure ?? '—';
            final time = latest?.recordedAt;
            return Row(
              children: [
                Icon(
                  LucideIcons.heartPulse,
                  size: 15,
                  color: recorded ? AppColors.emerald : AppColors.amber,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    recorded
                        ? (isAr
                              ? 'الضغط $bp${time == null ? '' : ' • ${DateFormat('HH:mm').format(time.toLocal())}'}'
                              : 'BP $bp${time == null ? '' : ' • ${DateFormat('HH:mm').format(time.toLocal())}'}')
                        : (isAr
                              ? 'العلامات الحيوية غير مسجلة بعد.'
                              : 'Vitals have not been recorded yet.'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: recorded
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: recorded ? AppColors.emerald : muted,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                recorded
                    ? OutlinedButton.icon(
                        onPressed: () => _recordVitals(entry, isAr),
                        icon: const Icon(LucideIcons.pencil, size: 12),
                        label: Text(
                          isAr ? 'تحديث' : 'Update',
                          style: const TextStyle(fontSize: 10.5),
                        ),
                      )
                    : FilledButton.icon(
                        onPressed: () => _recordVitals(entry, isAr),
                        icon: const Icon(LucideIcons.plus, size: 12),
                        label: Text(
                          isAr ? 'تسجيل' : 'Record',
                          style: const TextStyle(fontSize: 10.5),
                        ),
                      ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _queueAction(
    String label,
    IconData icon,
    Color color,
    VoidCallback onPressed,
  ) {
    return FilledButton.icon(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: color.withAlpha(26),
        foregroundColor: color,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        minimumSize: Size.zero,
        side: BorderSide(color: color.withAlpha(70)),
      ),
      icon: Icon(icon, size: 14),
      label: Text(label, style: const TextStyle(fontSize: 11)),
    );
  }

  Widget _emptyState(bool isAr, Color text, Color muted) {
    return PulseLiquidGlass(
      level: GlassLevel.subtle,
      padding: const EdgeInsets.all(28),
      child: Column(
        children: [
          const Icon(
            LucideIcons.clipboardCheck,
            size: 38,
            color: AppColors.emerald,
          ),
          const SizedBox(height: 10),
          Text(
            isAr ? 'لا يوجد مرضى في الطابور الآن' : 'No patients in the queue',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: text,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isAr
                ? 'ستظهر هنا التذاكر النشطة تلقائياً بعد تسجيل وصول المرضى.'
                : 'Active tickets appear here automatically after patients check in.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11.5, color: muted),
          ),
        ],
      ),
    );
  }

  Widget _errorBanner(bool isAr, String message, VoidCallback onRetry) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.rose.withAlpha(18),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.rose.withAlpha(60)),
      ),
      child: Row(
        children: [
          const Icon(LucideIcons.wifiOff, color: AppColors.rose, size: 17),
          const SizedBox(width: 8),
          Expanded(child: Text(message, style: const TextStyle(fontSize: 12))),
          TextButton(
            onPressed: onRetry,
            child: Text(isAr ? 'إعادة المحاولة' : 'Retry'),
          ),
        ],
      ),
    );
  }

  String _statusLabel(String status, bool isAr) {
    switch (status) {
      case 'WAITING':
        return isAr ? 'انتظار' : 'Waiting';
      case 'CALLED':
        return isAr ? 'تم النداء' : 'Called';
      case 'IN_SERVICE':
        return isAr ? 'داخل الخدمة' : 'In service';
      default:
        return status;
    }
  }

  PulseBadgeVariant _statusVariant(String status) {
    switch (status) {
      case 'WAITING':
        return PulseBadgeVariant.warning;
      case 'CALLED':
        return PulseBadgeVariant.cyan;
      case 'IN_SERVICE':
        return PulseBadgeVariant.info;
      default:
        return PulseBadgeVariant.neutral;
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'WAITING':
        return AppColors.amber;
      case 'CALLED':
        return AppColors.electricCyan;
      case 'IN_SERVICE':
        return AppColors.pulseBlue;
      default:
        return AppColors.textLightMuted;
    }
  }
}
