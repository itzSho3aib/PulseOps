import 'package:flutter/material.dart';
import '../../../core/widgets/dock_inset.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/pulse_badge.dart';
import '../../../core/widgets/pulse_liquid_glass.dart';

class SystemAdminDashboardScreen extends ConsumerStatefulWidget {
  const SystemAdminDashboardScreen({super.key});

  @override
  ConsumerState<SystemAdminDashboardScreen> createState() =>
      _SystemAdminDashboardScreenState();
}

class _SystemAdminDashboardScreenState
    extends ConsumerState<SystemAdminDashboardScreen> {
  final ApiClient _api = ApiClient();

  Map<String, dynamic>? _health;
  List<Map<String, dynamic>> _auditLogs = const [];
  bool _isLoading = true;
  String? _error;
  DateTime? _lastChecked;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final results = await Future.wait([
        _api.dio.get(ApiEndpoints.systemHealth),
        _api.dio.get(
          ApiEndpoints.auditLogs,
          queryParameters: {'page_size': 12},
        ),
      ]);

      final healthBody = results[0].data;
      final healthData = healthBody is Map && healthBody['data'] != null
          ? healthBody['data']
          : healthBody;

      final auditBody = results[1].data;
      final auditData = auditBody is Map && auditBody['data'] != null
          ? auditBody['data']
          : auditBody;
      final rawLogs = auditData is Map ? auditData['items'] : auditData;

      if (!mounted) return;
      setState(() {
        _health = healthData is Map
            ? Map<String, dynamic>.from(healthData)
            : null;
        _auditLogs = rawLogs is List
            ? rawLogs
                  .whereType<Map>()
                  .map((item) => Map<String, dynamic>.from(item))
                  .toList()
            : const [];
        _isLoading = false;
        _lastChecked = DateTime.now();
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = error.toString().contains('403')
            ? 'ليس لديك صلاحية لعرض صحة النظام أو سجلات التدقيق.'
            : 'تعذر الاتصال بخادم PulseOps. تأكد من تشغيل الخادم ثم أعد المحاولة.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark
        ? AppColors.textDarkSecondary
        : AppColors.textLightSecondary;
    final text = isDark
        ? AppColors.textDarkPrimary
        : AppColors.textLightPrimary;
    final health = _health;

    return LiquidGlassBackground(
      child: RefreshIndicator(
        onRefresh: _load,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(
            horizontal: context.isMobile ? 16 : 28,
            vertical: context.isMobile ? 20 : 28,
          ).copyWith(bottom: (context.isMobile ? 20 : 28) + dockInset(context)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _header(context, isAr, muted, text),
              const SizedBox(height: 16),
              _platformActions(context, isAr),
              const SizedBox(height: 18),
              if (_error != null) ...[
                _errorBanner(isAr, _error!),
                const SizedBox(height: 16),
              ],
              if (_isLoading && health == null)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 80),
                  child: Center(child: CircularProgressIndicator()),
                )
              else ...[
                _healthGrid(context, isAr, health, text, muted),
                const SizedBox(height: 20),
                _auditSection(isAr, muted, text),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context, bool isAr, Color muted, Color text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isAr ? 'صحة النظام والتدقيق' : 'System health & audit',
                style: TextStyle(
                  fontSize: context.isMobile ? 24 : 30,
                  fontWeight: FontWeight.w700,
                  color: text,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                isAr
                    ? 'بيانات حقيقية من /admin/health و /audit/logs — بدون مؤشرات وهمية.'
                    : 'Real data from /admin/health and /audit/logs — no simulated metrics.',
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
                  if (_lastChecked != null)
                    PulseBadge(
                      label: isAr
                          ? 'آخر فحص ${DateFormat('HH:mm:ss').format(_lastChecked!)}'
                          : 'Checked ${DateFormat('HH:mm:ss').format(_lastChecked!)}',
                      variant: PulseBadgeVariant.neutral,
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        IconButton.filledTonal(
          tooltip: isAr ? 'سجلات الذكاء الاصطناعي' : 'AI audit logs',
          onPressed: () => context.push('/ai-telemetry'),
          icon: const Icon(LucideIcons.bot, size: 19),
        ),
        const SizedBox(width: 6),
        IconButton.filledTonal(
          tooltip: isAr ? 'إعادة فحص النظام' : 'Check system again',
          onPressed: _isLoading ? null : _load,
          icon: _isLoading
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

  Widget _platformActions(BuildContext context, bool isAr) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.teal,
            foregroundColor: Colors.white,
          ),
          onPressed: () => context.push('/hospitals'),
          icon: const Icon(LucideIcons.building2, size: 17),
          label: Text(
            isAr
                ? 'المستشفيات — إضافة وإدارة'
                : 'Hospitals — add & manage',
          ),
        ),
        OutlinedButton.icon(
          onPressed: () => context.push('/team'),
          icon: const Icon(LucideIcons.userCog, size: 17),
          label: Text(
            isAr
                ? 'الحسابات والأدوار — ترقية مريض لأي دور'
                : 'Accounts & roles — promote a patient',
          ),
        ),
        FilledButton.tonalIcon(
          onPressed: () => context.push('/book?self=1'),
          icon: const Icon(
            LucideIcons.badgePercent,
            size: 17,
            color: AppColors.emerald,
          ),
          label: Text(
            isAr
                ? 'حجز كشف شخصي بخصم الكادر 50%'
                : 'Book personal check-up (50% staff off)',
          ),
        ),
      ],
    );
  }

  Widget _healthGrid(
    BuildContext context,
    bool isAr,
    Map<String, dynamic>? health,
    Color text,
    Color muted,
  ) {
    final databaseOk = health?['database']?.toString() == 'ok';
    final tiles = <Widget>[
      _healthTile(
        icon: LucideIcons.database,
        label: isAr ? 'قاعدة البيانات' : 'Database',
        value: health == null
            ? '—'
            : databaseOk
            ? (isAr ? 'متصلة' : 'Connected')
            : (isAr ? 'خطأ' : 'Error'),
        color: databaseOk ? AppColors.success : AppColors.rose,
        isGood: databaseOk,
      ),
      _healthTile(
        icon: LucideIcons.sparkles,
        label: isAr ? 'Gemini AI' : 'Gemini AI',
        value: _configuredLabel(isAr, health?['gemini_configured']),
        color: _configuredColor(health?['gemini_configured']),
        isGood: health?['gemini_configured'] == true,
      ),
      _healthTile(
        icon: LucideIcons.workflow,
        label: 'n8n',
        value: _configuredLabel(isAr, health?['n8n_configured']),
        color: _configuredColor(health?['n8n_configured']),
        isGood: health?['n8n_configured'] == true,
      ),
      _healthTile(
        icon: LucideIcons.mail,
        label: isAr ? 'بريد SMTP' : 'SMTP email',
        value: _configuredLabel(isAr, health?['smtp_configured']),
        color: _configuredColor(health?['smtp_configured']),
        isGood: health?['smtp_configured'] == true,
      ),
      _healthTile(
        icon: LucideIcons.radio,
        label: isAr ? 'عملاء Realtime' : 'Realtime clients',
        value: '${health?['websocket_clients'] ?? 0}',
        color: AppColors.electricCyan,
        isGood: true,
      ),
      _healthTile(
        icon: LucideIcons.tag,
        label: isAr ? 'إصدار الخادم' : 'Server version',
        value: health?['version']?.toString() ?? '—',
        color: AppColors.pulseBlue,
        isGood: true,
      ),
      _healthTile(
        icon: LucideIcons.terminal,
        label: isAr ? 'بيئة التشغيل' : 'Environment',
        value: health?['env']?.toString() ?? '—',
        color: AppColors.purple,
        isGood: true,
      ),
      _healthTile(
        icon: LucideIcons.clock,
        label: isAr ? 'آخر فحص' : 'Last check',
        value: _lastChecked == null
            ? '—'
            : DateFormat('HH:mm:ss').format(_lastChecked!),
        color: muted,
        isGood: true,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = context.isMobile ? 2 : 4;
        final spacing = 10.0;
        final width =
            (constraints.maxWidth - (spacing * (columns - 1))) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: tiles
              .map((tile) => SizedBox(width: width, child: tile))
              .toList(),
        );
      },
    );
  }

  Widget _healthTile({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
    required bool isGood,
  }) {
    return PulseLiquidGlass(
      level: GlassLevel.subtle,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 17, color: color),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: isGood ? color : AppColors.rose,
            ),
          ),
        ],
      ),
    );
  }

  Widget _auditSection(bool isAr, Color muted, Color text) {
    return PulseLiquidGlass(
      level: GlassLevel.medium,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                LucideIcons.scrollText,
                size: 18,
                color: AppColors.amber,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isAr
                      ? 'أحدث سجلات التدقيق (${_auditLogs.length})'
                      : 'Latest audit logs (${_auditLogs.length})',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: text,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () => context.push('/ai-telemetry'),
                icon: const Icon(LucideIcons.bot, size: 15),
                label: Text(isAr ? 'سجلات AI' : 'AI logs'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_auditLogs.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Text(
                isAr
                    ? 'لا توجد سجلات تدقيق بعد. ستظهر هنا تلقائياً عند تنفيذ أي إجراء.'
                    : 'No audit logs yet. They appear here automatically after actions.',
                style: TextStyle(fontSize: 12, color: muted),
              ),
            )
          else
            ..._auditLogs.map(
              (log) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.amber.withAlpha(20),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        LucideIcons.activity,
                        size: 15,
                        color: AppColors.amber,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _formatAction(log['action']?.toString() ?? ''),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: text,
                            ),
                          ),
                          Text(
                            '${log['user_email'] ?? (isAr ? 'نظام' : 'System')} • ${log['resource_type'] ?? '—'}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 10.5, color: muted),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _formatTime(log['created_at']),
                      style: TextStyle(fontSize: 10.5, color: muted),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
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
            onPressed: _load,
            child: Text(isAr ? 'إعادة المحاولة' : 'Retry'),
          ),
        ],
      ),
    );
  }

  String _configuredLabel(bool isAr, dynamic value) {
    if (value == null) return '—';
    if (value == true) return isAr ? 'مُهيأ' : 'Configured';
    return isAr ? 'غير مُهيأ' : 'Not configured';
  }

  Color _configuredColor(dynamic value) {
    return value == true ? AppColors.success : AppColors.rose;
  }

  String _formatAction(String action) {
    if (action.isEmpty) return '—';
    return action.replaceAll('_', ' ');
  }

  String _formatTime(dynamic raw) {
    final parsed = DateTime.tryParse(raw?.toString() ?? '');
    if (parsed == null) return '—';
    return DateFormat('HH:mm • dd/MM').format(parsed.toLocal());
  }
}
