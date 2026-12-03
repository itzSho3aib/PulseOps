import 'package:flutter/material.dart';
import '../../../core/widgets/dock_inset.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/pulse_badge.dart';
import '../../../core/widgets/pulse_liquid_glass.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/live_queue_provider.dart';

class QueueBoardScreen extends ConsumerStatefulWidget {
  const QueueBoardScreen({super.key});

  @override
  ConsumerState<QueueBoardScreen> createState() => _QueueBoardScreenState();
}

class _QueueBoardScreenState extends ConsumerState<QueueBoardScreen> {
  String? _selectedDepartmentId;
  String? _busyEntryId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final notifier = ref.read(liveQueueProvider.notifier);
      notifier.refresh();
      notifier.startAutoRefresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final queue = ref.watch(liveQueueProvider);
    final auth = ref.watch(authProvider);
    final role = auth.user?.role;
    final canManage = const {
      'admin',
      'hospital_admin',
      'manager',
      'department_manager',
      'doctor',
      'nurse',
      'receptionist',
      'reception',
      'system_admin',
    }.contains(role);

    final filtered = _selectedDepartmentId == null
        ? queue.entries
        : queue.entries
              .where((entry) => entry.departmentId == _selectedDepartmentId)
              .toList();

    final muted = isDark
        ? AppColors.textDarkSecondary
        : AppColors.textLightSecondary;
    final text = isDark
        ? AppColors.textDarkPrimary
        : AppColors.textLightPrimary;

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
              _header(isAr, queue, muted, text),
              const SizedBox(height: 18),
              _stats(isAr, filtered),
              const SizedBox(height: 18),
              if (queue.error != null) ...[
                _errorBanner(isAr, queue.error!),
                const SizedBox(height: 14),
              ],
              if (queue.departments.isNotEmpty)
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: Text(isAr ? 'كل الأقسام' : 'All departments'),
                      selected: _selectedDepartmentId == null,
                      onSelected: (_) =>
                          setState(() => _selectedDepartmentId = null),
                    ),
                    ...queue.departments.map(
                      (department) => ChoiceChip(
                        label: Text(department.name),
                        selected: _selectedDepartmentId == department.id,
                        onSelected: (_) => setState(
                          () => _selectedDepartmentId = department.id,
                        ),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 18),
              if (queue.isLoading && queue.entries.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 80),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (!queue.isLoading && filtered.isEmpty)
                _emptyState(isAr, muted)
              else
                ..._buildGroups(isAr, filtered, canManage, muted, text),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(bool isAr, LiveQueueState queue, Color muted, Color text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isAr ? 'لوحة الطوابير الحية' : 'Live queue board',
                style: TextStyle(
                  fontSize: context.isMobile ? 24 : 30,
                  fontWeight: FontWeight.w700,
                  color: text,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                isAr
                    ? 'تحديث فوري ومباشر لجميع التذاكر وحالة الانتظار.'
                    : 'Real-time live queue feed and ticket status.',
                style: TextStyle(fontSize: 13, color: muted),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  PulseBadge(
                    label: isAr ? 'بيانات حقيقية' : 'Live backend data',
                    variant: PulseBadgeVariant.success,
                    icon: LucideIcons.database,
                  ),
                  if (queue.lastUpdated != null)
                    PulseBadge(
                      label: isAr
                          ? 'آخر تحديث ${DateFormat('HH:mm:ss').format(queue.lastUpdated!)}'
                          : 'Updated ${DateFormat('HH:mm:ss').format(queue.lastUpdated!)}',
                      variant: PulseBadgeVariant.neutral,
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        IconButton.filledTonal(
          tooltip: isAr ? 'تحديث الطوابير' : 'Refresh queues',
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

  Widget _stats(bool isAr, List<LiveQueueEntry> entries) {
    final waiting = entries.where((e) => e.status == 'WAITING').length;
    final called = entries.where((e) => e.status == 'CALLED').length;
    final inService = entries.where((e) => e.status == 'IN_SERVICE').length;
    final completed = entries
        .where((e) => e.status == 'DONE' || e.status == 'COMPLETED')
        .length;

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        _StatPill(
          icon: LucideIcons.hourglass,
          label: isAr ? 'في الانتظار' : 'Waiting',
          value: '$waiting',
          color: AppColors.amber,
        ),
        _StatPill(
          icon: LucideIcons.megaphone,
          label: isAr ? 'تم النداء' : 'Called',
          value: '$called',
          color: AppColors.electricCyan,
        ),
        _StatPill(
          icon: LucideIcons.stethoscope,
          label: isAr ? 'داخل الخدمة' : 'In service',
          value: '$inService',
          color: AppColors.emerald,
        ),
        _StatPill(
          icon: LucideIcons.checkCircle2,
          label: isAr ? 'مكتمل' : 'Completed',
          value: '$completed',
          color: AppColors.textLightMuted,
        ),
      ],
    );
  }

  List<Widget> _buildGroups(
    bool isAr,
    List<LiveQueueEntry> entries,
    bool canManage,
    Color muted,
    Color text,
  ) {
    final active = entries.where((entry) => entry.isActive).toList();
    final finished = entries
        .where((entry) => entry.status == 'DONE' || entry.status == 'SKIPPED')
        .toList();

    final widgets = <Widget>[];
    if (active.isNotEmpty) {
      widgets.add(
        _sectionTitle(
          isAr
              ? 'الطوابير النشطة (${active.length})'
              : 'Active queues (${active.length})',
          text,
        ),
      );
      widgets.add(const SizedBox(height: 10));
      for (final entry in active) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _entryCard(isAr, entry, canManage, muted, text),
          ),
        );
      }
    }
    if (finished.isNotEmpty) {
      widgets.add(const SizedBox(height: 8));
      widgets.add(
        _sectionTitle(
          isAr
              ? 'منتهية اليوم (${finished.length})'
              : 'Finished today (${finished.length})',
          text,
        ),
      );
      widgets.add(const SizedBox(height: 10));
      for (final entry in finished) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _entryCard(isAr, entry, false, muted, text),
          ),
        );
      }
    }
    return widgets;
  }

  Widget _sectionTitle(String title, Color color) {
    return Text(
      title,
      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: color),
    );
  }

  Widget _entryCard(
    bool isAr,
    LiveQueueEntry entry,
    bool canManage,
    Color muted,
    Color text,
  ) {
    final isBusy = _busyEntryId == entry.id;
    final statusColor = _statusColor(entry.status);
    final actions = <Widget>[];

    if (canManage && !isBusy) {
      if (entry.status == 'WAITING') {
        actions.add(
          _actionButton(
            isAr ? 'نادِ المريض' : 'Call patient',
            LucideIcons.megaphone,
            AppColors.electricCyan,
            () => _runAction(entry, 'call', isAr),
          ),
        );
      } else if (entry.status == 'CALLED') {
        actions.add(
          _actionButton(
            isAr ? 'ابدأ الخدمة' : 'Start service',
            LucideIcons.play,
            AppColors.emerald,
            () => _runAction(entry, 'start', isAr),
          ),
        );
        actions.add(
          _actionButton(
            isAr ? 'تخطّي' : 'Skip',
            LucideIcons.skipForward,
            AppColors.amber,
            () => _runAction(entry, 'skip', isAr),
          ),
        );
      } else if (entry.status == 'IN_SERVICE') {
        actions.add(
          _actionButton(
            isAr ? 'إنهاء الزيارة' : 'Complete visit',
            LucideIcons.checkCircle2,
            AppColors.emerald,
            () => _runAction(entry, 'complete', isAr),
          ),
        );
      }
    }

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
                    fontSize: 16,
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
                              fontWeight: FontWeight.w800,
                              color: text,
                            ),
                          ),
                        ),
                        PulseBadge(
                          label: _statusLabel(entry.status, isAr),
                          variant: _statusVariant(entry.status),
                          fontSize: 10,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${entry.departmentName} • ${entry.doctorName.isEmpty ? (isAr ? 'طبيب غير محدد' : 'Unassigned doctor') : entry.doctorName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.5, color: muted),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        _meta(
                          LucideIcons.clock,
                          isAr
                              ? 'انتظار ${entry.waitedMinutes} د'
                              : 'Wait ${entry.waitedMinutes} min',
                          muted,
                        ),
                        if (entry.arrivalTime != null)
                          _meta(
                            LucideIcons.logIn,
                            isAr
                                ? 'وصول ${DateFormat('HH:mm').format(entry.arrivalTime!.toLocal())}'
                                : 'Arrived ${DateFormat('HH:mm').format(entry.arrivalTime!.toLocal())}',
                            muted,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (isBusy)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: LinearProgressIndicator(minHeight: 3),
            )
          else if (actions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Wrap(spacing: 8, runSpacing: 8, children: actions),
            ),
        ],
      ),
    );
  }

  Widget _meta(IconData icon, String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 10.5, color: color)),
      ],
    );
  }

  Widget _actionButton(
    String label,
    IconData icon,
    Color color,
    VoidCallback onPressed,
  ) {
    return FilledButton.icon(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: color.withAlpha(28),
        foregroundColor: color,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        minimumSize: Size.zero,
        side: BorderSide(color: color.withAlpha(75)),
      ),
      icon: Icon(icon, size: 15),
      label: Text(label, style: const TextStyle(fontSize: 11.5)),
    );
  }

  Future<void> _runAction(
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
    if (error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error)));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'تم تحديث حالة التذكرة ${entry.ticketNumber}.'
                : 'Ticket ${entry.ticketNumber} updated.',
          ),
        ),
      );
    }
  }

  Widget _errorBanner(bool isAr, String error) {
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
          Expanded(child: Text(error, style: const TextStyle(fontSize: 12))),
          TextButton(
            onPressed: () => ref.read(liveQueueProvider.notifier).refresh(),
            child: Text(isAr ? 'إعادة المحاولة' : 'Retry'),
          ),
        ],
      ),
    );
  }

  Widget _emptyState(bool isAr, Color muted) {
    return PulseLiquidGlass(
      level: GlassLevel.subtle,
      padding: const EdgeInsets.all(28),
      child: Column(
        children: [
          const Icon(
            LucideIcons.listOrdered,
            size: 36,
            color: AppColors.electricCyan,
          ),
          const SizedBox(height: 10),
          Text(
            isAr
                ? 'لا توجد تذاكر في الطوابير لهذا اليوم بعد.'
                : 'No queue tickets for today yet.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: muted),
          ),
        ],
      ),
    );
  }

  String _statusLabel(String status, bool isAr) {
    switch (status) {
      case 'WAITING':
        return isAr ? 'في الانتظار' : 'Waiting';
      case 'CALLED':
        return isAr ? 'تم النداء' : 'Called';
      case 'IN_SERVICE':
        return isAr ? 'داخل الخدمة' : 'In service';
      case 'DONE':
      case 'COMPLETED':
        return isAr ? 'مكتمل' : 'Completed';
      case 'SKIPPED':
        return isAr ? 'متخطى' : 'Skipped';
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
      case 'DONE':
      case 'COMPLETED':
        return PulseBadgeVariant.success;
      case 'SKIPPED':
        return PulseBadgeVariant.danger;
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
      case 'DONE':
      case 'COMPLETED':
        return AppColors.emerald;
      case 'SKIPPED':
        return AppColors.rose;
      default:
        return AppColors.textLightMuted;
    }
  }
}

class _StatPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatPill({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              color: isDark
                  ? AppColors.textDarkSecondary
                  : AppColors.textLightSecondary,
            ),
          ),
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
}
