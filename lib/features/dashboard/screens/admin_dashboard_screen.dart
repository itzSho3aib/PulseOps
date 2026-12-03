import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/pulse_badge.dart';
import '../../../core/widgets/pulse_liquid_glass.dart';
import '../../analytics/providers/ops_analytics_provider.dart';
import '../../auth/providers/auth_provider.dart';

class AdminDashboardScreen extends ConsumerStatefulWidget {
  final bool isManager;

  const AdminDashboardScreen({super.key, this.isManager = false});

  @override
  ConsumerState<AdminDashboardScreen> createState() =>
      _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(opsAnalyticsProvider.notifier).refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final auth = ref.watch(authProvider);
    final analytics = ref.watch(opsAnalyticsProvider);
    final overview = analytics.overview;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? AppColors.slate400 : AppColors.slate600;
    final text = isDark
        ? AppColors.textDarkPrimary
        : AppColors.textLightPrimary;

    return LiquidGlassBackground(
      child: RefreshIndicator(
        onRefresh: () => ref.read(opsAnalyticsProvider.notifier).refresh(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(
            horizontal: context.isMobile ? 16 : 28,
            vertical: context.isMobile ? 20 : 28,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(
                context,
                isAr,
                auth.user?.name,
                analytics,
                muted,
                text,
              ),
              const SizedBox(height: 14),
              _buildQuickActions(
                context,
                isAr,
                text,
                (auth.user?.role ?? '').toLowerCase(),
              ),
              const SizedBox(height: 22),
              if (analytics.error != null && overview == null)
                _buildErrorCard(isAr, analytics.error!)
              else if (analytics.isLoading && overview == null)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 80),
                  child: Center(child: CircularProgressIndicator()),
                )
              else ...[
                if (analytics.error != null) ...[
                  _buildWarningBanner(isAr, analytics.error!),
                  const SizedBox(height: 16),
                ],
                _buildKpis(isAr, overview),
                const SizedBox(height: 22),
                _buildFlowPipeline(isAr, analytics, muted, text),
                const SizedBox(height: 22),
                if (context.isDesktop)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 6,
                        child: _buildDepartmentLoad(
                          isAr,
                          overview,
                          muted,
                          text,
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        flex: 5,
                        child: _buildLiveQueues(isAr, analytics, muted, text),
                      ),
                    ],
                  )
                else ...[
                  _buildDepartmentLoad(isAr, overview, muted, text),
                  const SizedBox(height: 20),
                  _buildLiveQueues(isAr, analytics, muted, text),
                ],
                const SizedBox(height: 20),
                if (context.isDesktop)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 5,
                        child: _buildBottlenecks(isAr, analytics, muted, text),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        flex: 6,
                        child: _buildUtilization(isAr, analytics, muted, text),
                      ),
                    ],
                  )
                else ...[
                  _buildBottlenecks(isAr, analytics, muted, text),
                  const SizedBox(height: 20),
                  _buildUtilization(isAr, analytics, muted, text),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    bool isAr,
    String? name,
    OpsAnalyticsState analytics,
    Color muted,
    Color text,
  ) {
    final updated = analytics.lastUpdated;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.isManager
                    ? (isAr ? 'لوحة مدير القسم' : 'Department Manager')
                    : (isAr
                          ? 'مركز القيادة والتشغيل'
                          : 'Operations Command Center'),
                style: TextStyle(
                  fontSize: context.isMobile ? 24 : 30,
                  fontWeight: FontWeight.w700,
                  color: text,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                isAr
                    ? 'مرحباً ${name ?? ''} — كل الأرقام أدناه من قاعدة بيانات PulseOps مباشرة.'
                    : 'Welcome ${name ?? ''} — every number below comes directly from PulseOps.',
                style: TextStyle(fontSize: 13, color: muted),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  PulseBadge(
                    label: isAr ? 'بيانات حقيقية' : 'Live backend data',
                    variant: PulseBadgeVariant.success,
                    icon: LucideIcons.database,
                  ),
                  if (updated != null)
                    PulseBadge(
                      label: isAr
                          ? 'آخر تحديث ${DateFormat('HH:mm').format(updated)}'
                          : 'Updated ${DateFormat('HH:mm').format(updated)}',
                      variant: PulseBadgeVariant.neutral,
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Column(
          children: [
            IconButton.filledTonal(
              tooltip: isAr ? 'تحديث البيانات' : 'Refresh data',
              onPressed: analytics.isLoading
                  ? null
                  : () => ref.read(opsAnalyticsProvider.notifier).refresh(),
              icon: analytics.isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(LucideIcons.refreshCw, size: 19),
            ),
            const SizedBox(height: 8),
            IconButton.filledTonal(
              tooltip: isAr ? 'لوحة الطوابير' : 'Queue board',
              onPressed: () => context.go('/queue-board'),
              icon: const Icon(LucideIcons.listOrdered, size: 19),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildQuickActions(
    BuildContext context,
    bool isAr,
    Color text,
    String role,
  ) {
    final canManageTeam = role == 'admin' || role == 'hospital_admin';
    final actions = <({String label, IconData icon, Color color, String route})>[
      (
        label: isAr ? 'المواعيد' : 'Appointments',
        icon: LucideIcons.calendarDays,
        color: AppColors.pulseBlue,
        route: '/appointments',
      ),
      (
        label: isAr ? 'كشف بخصم 50%' : 'Check-up • 50% off',
        icon: LucideIcons.badgePercent,
        color: AppColors.emerald,
        route: '/book?self=1',
      ),
      if (canManageTeam)
        (
          label: isAr ? 'الفريق والصلاحيات' : 'Team & roles',
          icon: LucideIcons.userCog,
          color: AppColors.emerald,
          route: '/team',
        ),
      (
        label: isAr ? 'التقارير' : 'Reports',
        icon: LucideIcons.fileBarChart2,
        color: AppColors.amber,
        route: '/reports',
      ),
      (
        label: isAr ? 'لوحة الطوابير' : 'Queue board',
        icon: LucideIcons.listOrdered,
        color: AppColors.electricCyan,
        route: '/queue-board',
      ),
      (
        label: isAr ? 'المساعد الذكي' : 'AI assistant',
        icon: LucideIcons.bot,
        color: AppColors.pulseTeal,
        route: '/ai-assistant',
      ),
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: actions.map((action) {
        return Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => context.go(action.route),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: action.color.withAlpha(14),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: action.color.withAlpha(45)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(action.icon, size: 15, color: action.color),
                  const SizedBox(width: 7),
                  Text(
                    action.label,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: text,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Icon(
                    Directionality.of(context).name == 'rtl'
                        ? LucideIcons.chevronLeft
                        : LucideIcons.chevronRight,
                    size: 13,
                    color: action.color,
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildKpis(bool isAr, OpsOverview? overview) {
    final avgWait = overview?.avgWaitMinutes;
    final noShow = overview?.noShowRate30d;
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1200
            ? 5
            : constraints.maxWidth >= 780
            ? 3
            : 2;
        final ratio = constraints.maxWidth >= 1200
            ? 1.55
            : constraints.maxWidth >= 780
            ? 1.7
            : 1.2;
        return GridView.count(
          crossAxisCount: columns,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: ratio,
          children: [
            _MetricCard(
              icon: LucideIcons.calendarCheck,
              color: AppColors.electricCyan,
              title: isAr ? 'مواعيد اليوم' : 'Appointments today',
              value: '${overview?.totalAppointments ?? 0}',
              subtitle: isAr ? 'من قاعدة البيانات' : 'From the database',
            ),
            _MetricCard(
              icon: LucideIcons.users,
              color: AppColors.emerald,
              title: isAr ? 'في الطوابير الآن' : 'In queues now',
              value: '${overview?.activeQueueEntries ?? 0}',
              subtitle: isAr ? 'في انتظار/داخل الخدمة' : 'Waiting / in service',
            ),
            _MetricCard(
              icon: LucideIcons.clock,
              color: AppColors.amber,
              title: isAr ? 'متوسط الانتظار' : 'Average wait',
              value: avgWait == null
                  ? '—'
                  : '${avgWait.toStringAsFixed(0)} ${isAr ? 'د' : 'min'}',
              subtitle: isAr ? 'اليوم' : 'Today',
            ),
            _MetricCard(
              icon: LucideIcons.calendarPlus,
              color: AppColors.pulseBlue,
              title: isAr ? 'مواعيد 7 أيام' : 'Upcoming 7 days',
              value: '${overview?.upcoming7d ?? 0}',
              subtitle: isAr ? 'مؤكدة ومحجوزة' : 'Booked & confirmed',
            ),
            _MetricCard(
              icon: LucideIcons.userX,
              color: AppColors.rose,
              title: isAr ? 'عدم الحضور (30 يوم)' : 'No-show (30 days)',
              value: noShow == null
                  ? '—'
                  : '${(noShow * 100).toStringAsFixed(1)}%',
              subtitle: isAr ? 'من المواعيد المكتملة' : 'Of completed visits',
            ),
          ],
        );
      },
    );
  }

  Widget _buildFlowPipeline(
    bool isAr,
    OpsAnalyticsState analytics,
    Color muted,
    Color text,
  ) {
    final waiting = analytics.queues.fold<int>(0, (sum, q) => sum + q.waiting);
    final called = analytics.queues.fold<int>(0, (sum, q) => sum + q.called);
    final inService = analytics.queues.fold<int>(
      0,
      (sum, q) => sum + q.inService,
    );
    final completed = analytics.queues.fold<int>(
      0,
      (sum, q) => sum + q.completed,
    );
    final stages = [
      (
        label: isAr ? 'حجوزات اليوم' : 'Booked today',
        value: analytics.overview?.totalAppointments ?? 0,
        icon: LucideIcons.calendarCheck,
        color: AppColors.pulseBlue,
      ),
      (
        label: isAr ? 'في الانتظار' : 'Waiting',
        value: waiting,
        icon: LucideIcons.hourglass,
        color: AppColors.amber,
      ),
      (
        label: isAr ? 'تم النداء' : 'Called',
        value: called,
        icon: LucideIcons.bellRing,
        color: AppColors.electricCyan,
      ),
      (
        label: isAr ? 'داخل الكشف' : 'In consultation',
        value: inService,
        icon: LucideIcons.stethoscope,
        color: AppColors.emerald,
      ),
      (
        label: isAr ? 'مكتمل' : 'Completed',
        value: completed,
        icon: LucideIcons.checkCircle2,
        color: AppColors.success,
      ),
    ];

    return _SectionCard(
      title: isAr ? 'خط التدفق التشغيلي' : 'Live flow pipeline',
      subtitle: isAr
          ? 'حركة اليوم لحظياً من /analytics و/queues'
          : 'Today’s live movement from /analytics and /queues',
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (var i = 0; i < stages.length; i++) ...[
              Container(
                width: 150,
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: stages[i].color.withAlpha(14),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: stages[i].color.withAlpha(50)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(stages[i].icon, size: 16, color: stages[i].color),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            stages[i].label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 9),
                    Text(
                      '${stages[i].value}',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        height: 1,
                        color: stages[i].color,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      i == 0
                          ? (isAr ? 'إجمالي الحجوزات' : 'Total bookings')
                          : (isAr ? 'لحظي الآن' : 'Live right now'),
                      style: TextStyle(fontSize: 9, color: muted),
                    ),
                  ],
                ),
              ),
              if (i < stages.length - 1)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 7),
                  child: Icon(
                    isAr ? LucideIcons.arrowLeft : LucideIcons.arrowRight,
                    size: 17,
                    color: muted.withAlpha(130),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _twinMetric(String label, int value, Color color, Color muted) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$value',
            style: TextStyle(
              fontSize: 18,
              height: 1,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 8.5, color: muted),
          ),
        ],
      ),
    );
  }

  Widget _buildDepartmentLoad(
    bool isAr,
    OpsOverview? overview,
    Color muted,
    Color text,
  ) {
    final rows = overview?.perDepartment ?? const <DeptLoad>[];
    final maxCount = rows.fold<int>(
      0,
      (max, row) => row.count > max ? row.count : max,
    );
    return _SectionCard(
      title: isAr ? 'توزيع المواعيد على الأقسام' : 'Appointments by department',
      subtitle: isAr
          ? 'اليوم — مصدرها /analytics/overview'
          : 'Today — from /analytics/overview',
      child: rows.isEmpty
          ? _emptyText(
              isAr,
              'لا توجد أقسام أو مواعيد مسجلة اليوم.',
              'No departments or appointments today.',
              muted,
            )
          : Column(
              children: rows.map((row) {
                final ratio = maxCount == 0 ? 0.0 : row.count / maxCount;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 120,
                        child: Text(
                          row.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: text),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: LinearProgressIndicator(
                            value: ratio.clamp(0.0, 1.0),
                            minHeight: 8,
                            backgroundColor: muted.withAlpha(25),
                            color: AppColors.electricCyan,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 30,
                        child: Text(
                          '${row.count}',
                          textAlign: TextAlign.end,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: text,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
    );
  }

  Widget _buildLiveQueues(
    bool isAr,
    OpsAnalyticsState analytics,
    Color muted,
    Color text,
  ) {
    final rows = analytics.queues
        .where((q) => q.active > 0 || q.completed > 0)
        .toList();
    final isDark = text.computeLuminance() > 0.5;

    return _SectionCard(
      title: isAr ? 'التوأم الرقمي للعيادات' : 'Clinic digital twin',
      subtitle: isAr
          ? 'شبكة العيادات الحية مباشرة من /queues'
          : 'Live clinic floor grid from /queues',
      child: rows.isEmpty
          ? _emptyText(
              isAr,
              'لا توجد طوابير نشطة اليوم.',
              'No active queues today.',
              muted,
            )
          : LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 760
                    ? 3
                    : constraints.maxWidth >= 480
                    ? 2
                    : 1;
                final width =
                    (constraints.maxWidth - (columns - 1) * 10) / columns;
                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: rows.map((row) {
                    final total = row.active + row.completed;
                    final ratio = total == 0 ? 0.0 : row.active / total;
                    final accent = row.active > 0
                        ? AppColors.emerald
                        : AppColors.slate400;
                    return SizedBox(
                      width: width,
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.white.withAlpha(6)
                              : Colors.white.withAlpha(190),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: accent.withAlpha(45)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 30,
                                  height: 30,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: accent.withAlpha(18),
                                    borderRadius: BorderRadius.circular(9),
                                  ),
                                  child: Icon(
                                    LucideIcons.building2,
                                    size: 15,
                                    color: accent,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    row.departmentName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: text,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: accent.withAlpha(18),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 5,
                                        height: 5,
                                        decoration: BoxDecoration(
                                          color: accent,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        row.active > 0
                                            ? (isAr ? 'نشط' : 'Live')
                                            : (isAr ? 'هادئ' : 'Idle'),
                                        style: TextStyle(
                                          fontSize: 8.5,
                                          fontWeight: FontWeight.w800,
                                          color: accent,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 11),
                            Row(
                              children: [
                                _twinMetric(
                                  isAr ? 'انتظار' : 'Waiting',
                                  row.waiting,
                                  AppColors.amber,
                                  muted,
                                ),
                                _twinMetric(
                                  isAr ? 'مناداة' : 'Called',
                                  row.called,
                                  AppColors.electricCyan,
                                  muted,
                                ),
                                _twinMetric(
                                  isAr ? 'داخل الخدمة' : 'In service',
                                  row.inService,
                                  AppColors.emerald,
                                  muted,
                                ),
                                _twinMetric(
                                  isAr ? 'مكتمل' : 'Done',
                                  row.completed,
                                  AppColors.pulseBlue,
                                  muted,
                                ),
                              ],
                            ),
                            const SizedBox(height: 9),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(20),
                              child: LinearProgressIndicator(
                                value: ratio.clamp(0.0, 1.0),
                                minHeight: 5,
                                backgroundColor: muted.withAlpha(25),
                                color: accent,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              isAr
                                  ? '${row.active} نشط من $total زيارة اليوم'
                                  : '${row.active} active of $total visits today',
                              style: TextStyle(fontSize: 8.5, color: muted),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
    );
  }

  Widget _buildBottlenecks(
    bool isAr,
    OpsAnalyticsState analytics,
    Color muted,
    Color text,
  ) {
    final rows = analytics.bottlenecks;
    return _SectionCard(
      title: isAr ? 'الاختناقات المرصودة' : 'Detected bottlenecks',
      subtitle: isAr ? 'تحليل آخر 14 يوماً' : 'Last 14 days analysis',
      child: rows.isEmpty
          ? Row(
              children: [
                const Icon(
                  LucideIcons.checkCircle2,
                  color: AppColors.success,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isAr
                        ? 'لا توجد اختناقات تشغيلية مرصودة حالياً.'
                        : 'No operational bottlenecks detected right now.',
                    style: TextStyle(fontSize: 12, color: muted),
                  ),
                ),
              ],
            )
          : Column(
              children: rows.map((row) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.amber.withAlpha(18),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.amber.withAlpha(55)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        row.departmentName,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: text,
                        ),
                      ),
                      const SizedBox(height: 4),
                      ...row.findings.map(
                        (f) => Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Text(
                            '• $f',
                            style: TextStyle(
                              fontSize: 11.5,
                              height: 1.4,
                              color: muted,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
    );
  }

  Widget _buildUtilization(
    bool isAr,
    OpsAnalyticsState analytics,
    Color muted,
    Color text,
  ) {
    final rows = analytics.utilization.take(8).toList();
    return _SectionCard(
      title: isAr ? 'استغلال الأطباء' : 'Doctor utilization',
      subtitle: isAr ? 'آخر 14 يوماً' : 'Last 14 days',
      child: rows.isEmpty
          ? _emptyText(
              isAr,
              'لا توجد جداول أطباء متاحة لهذا الحساب.',
              'No doctor schedules available for this account.',
              muted,
            )
          : Column(
              children: rows.map((row) {
                final value = (row.utilization ?? 0).clamp(0.0, 1.0);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              row.doctorName,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: text,
                              ),
                            ),
                          ),
                          Text(
                            '${(value * 100).toStringAsFixed(0)}%',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: value >= 0.85
                                  ? AppColors.rose
                                  : value >= 0.6
                                  ? AppColors.amber
                                  : AppColors.success,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${row.departmentName} • ${row.bookedSlots}/${row.capacitySlots}',
                        style: TextStyle(fontSize: 10.5, color: muted),
                      ),
                      const SizedBox(height: 5),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: LinearProgressIndicator(
                          value: value,
                          minHeight: 6,
                          backgroundColor: muted.withAlpha(25),
                          color: value >= 0.85
                              ? AppColors.rose
                              : value >= 0.6
                              ? AppColors.amber
                              : AppColors.success,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
    );
  }

  Widget _buildErrorCard(bool isAr, String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.rose.withAlpha(18),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.rose.withAlpha(60)),
      ),
      child: Column(
        children: [
          const Icon(LucideIcons.wifiOff, size: 36, color: AppColors.rose),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, height: 1.5),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => ref.read(opsAnalyticsProvider.notifier).refresh(),
            icon: const Icon(LucideIcons.refreshCw, size: 17),
            label: Text(isAr ? 'إعادة المحاولة' : 'Try again'),
          ),
        ],
      ),
    );
  }

  Widget _buildWarningBanner(bool isAr, String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.amber.withAlpha(20),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.amber.withAlpha(60)),
      ),
      child: Row(
        children: [
          const Icon(
            LucideIcons.alertTriangle,
            color: AppColors.amber,
            size: 17,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(fontSize: 12, height: 1.4),
            ),
          ),
          TextButton(
            onPressed: () => ref.read(opsAnalyticsProvider.notifier).refresh(),
            child: Text(isAr ? 'تحديث' : 'Retry'),
          ),
        ],
      ),
    );
  }

  Widget _emptyText(bool isAr, String ar, String en, Color color) {
    return Text(isAr ? ar : en, style: TextStyle(fontSize: 12, color: color));
  }
}

class _MetricCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String value;
  final String subtitle;

  const _MetricCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.value,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return PulseLiquidGlass(
      level: GlassLevel.subtle,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: color.withAlpha(28),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 17, color: color),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: isDark ? AppColors.slate400 : AppColors.slate600,
                  ),
                ),
              ),
            ],
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.white : AppColors.textLightPrimary,
              ),
            ),
          ),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              color: isDark
                  ? AppColors.textLightMuted
                  : AppColors.textLightMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;

  const _SectionCard({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return PulseLiquidGlass(
      level: GlassLevel.medium,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: isDark ? Colors.white : AppColors.textLightPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 10.5,
              color: isDark
                  ? AppColors.textLightMuted
                  : AppColors.textLightMuted,
            ),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}
