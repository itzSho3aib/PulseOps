import 'package:flutter/material.dart';
import '../../../core/widgets/dock_inset.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/pulse_badge.dart';
import '../../../core/widgets/pulse_liquid_glass.dart';

class SystemAdminAiTelemetryScreen extends ConsumerStatefulWidget {
  const SystemAdminAiTelemetryScreen({super.key});

  @override
  ConsumerState<SystemAdminAiTelemetryScreen> createState() =>
      _SystemAdminAiTelemetryScreenState();
}

class _SystemAdminAiTelemetryScreenState
    extends ConsumerState<SystemAdminAiTelemetryScreen> {
  final ApiClient _api = ApiClient();
  final TextEditingController _searchController = TextEditingController();

  List<Map<String, dynamic>> _logs = const [];
  bool _isLoading = true;
  String? _error;
  String _statusFilter = 'ALL';
  int _total = 0;
  DateTime? _lastLoaded;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() => setState(() {}));
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final response = await _api.dio.get(
        ApiEndpoints.aiAuditLogs,
        queryParameters: {'page_size': 50},
      );
      final body = response.data;
      final data = body is Map && body['data'] != null ? body['data'] : body;
      final rawItems = data is Map ? data['items'] : data;
      if (!mounted) return;
      setState(() {
        _logs = rawItems is List
            ? rawItems
                  .whereType<Map>()
                  .map((item) => Map<String, dynamic>.from(item))
                  .toList()
            : const [];
        _total = data is Map
            ? (data['total'] as num?)?.toInt() ?? _logs.length
            : _logs.length;
        _isLoading = false;
        _lastLoaded = DateTime.now();
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = error.toString().contains('403')
            ? 'ليس لديك صلاحية لعرض سجلات الذكاء الاصطناعي.'
            : 'تعذر تحميل سجلات الذكاء الاصطناعي من الخادم.';
      });
    }
  }

  List<Map<String, dynamic>> get _filtered {
    final query = _searchController.text.trim().toLowerCase();
    return _logs.where((log) {
      final status = log['execution_status']?.toString().toUpperCase() ?? '';
      final matchesStatus = switch (_statusFilter) {
        'SUCCESS' =>
          status.contains('OK') ||
              status.contains('SUCCESS') ||
              status.contains('COMPLETED'),
        'ERROR' =>
          status.contains('ERROR') ||
              status.contains('FAIL') ||
              status.contains('DENIED'),
        _ => true,
      };
      if (!matchesStatus) return false;
      if (query.isEmpty) return true;
      final haystack = [
        log['user_email'],
        log['tool_requested'],
        log['intent'],
        log['model'],
      ].join(' ').toLowerCase();
      return haystack.contains(query);
    }).toList();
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
    final filtered = _filtered;
    final successful = _logs.where((log) {
      final status = log['execution_status']?.toString().toUpperCase() ?? '';
      return status.contains('OK') ||
          status.contains('SUCCESS') ||
          status.contains('COMPLETED');
    }).length;
    final failed = _logs.where((log) {
      final status = log['execution_status']?.toString().toUpperCase() ?? '';
      return status.contains('ERROR') ||
          status.contains('FAIL') ||
          status.contains('DENIED');
    }).length;
    final latencies = _logs
        .map((log) => (log['latency_ms'] as num?)?.toInt())
        .whereType<int>()
        .toList();
    final avgLatency = latencies.isEmpty
        ? 0
        : (latencies.reduce((a, b) => a + b) / latencies.length).round();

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
              const SizedBox(height: 18),
              if (_error != null) ...[
                _errorBanner(isAr, _error!),
                const SizedBox(height: 16),
              ],
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _kpi(
                    isAr ? 'إجمالي السجلات' : 'Total logs',
                    '$_total',
                    AppColors.pulseBlue,
                    LucideIcons.database,
                  ),
                  _kpi(
                    isAr ? 'ناجحة' : 'Successful',
                    '$successful',
                    AppColors.success,
                    LucideIcons.checkCircle2,
                  ),
                  _kpi(
                    isAr ? 'فاشلة' : 'Failed',
                    '$failed',
                    AppColors.rose,
                    LucideIcons.xCircle,
                  ),
                  _kpi(
                    isAr ? 'متوسط الاستجابة' : 'Avg latency',
                    '$avgLatency ms',
                    AppColors.amber,
                    LucideIcons.timer,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              PulseLiquidGlass(
                level: GlassLevel.medium,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            decoration: InputDecoration(
                              isDense: true,
                              hintText: isAr
                                  ? 'ابحث بالمستخدم أو الأداة أو النية...'
                                  : 'Search user, tool, or intent...',
                              prefixIcon: const Icon(
                                LucideIcons.search,
                                size: 18,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        IconButton.filledTonal(
                          tooltip: isAr ? 'تحديث السجلات' : 'Refresh logs',
                          onPressed: _isLoading ? null : _load,
                          icon: _isLoading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(LucideIcons.refreshCw, size: 19),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _filterChip(isAr ? 'الكل' : 'All', 'ALL'),
                        _filterChip(isAr ? 'ناجحة' : 'Successful', 'SUCCESS'),
                        _filterChip(isAr ? 'فاشلة' : 'Failed', 'ERROR'),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (_isLoading && _logs.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 70),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (filtered.isEmpty)
                PulseLiquidGlass(
                  level: GlassLevel.subtle,
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    children: [
                      const Icon(
                        LucideIcons.bot,
                        size: 36,
                        color: AppColors.electricCyan,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        isAr
                            ? 'لا توجد سجلات AI مطابقة. ستُسجّل تلقائياً عند استخدام المساعد.'
                            : 'No matching AI logs. They are recorded automatically when the assistant is used.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: muted),
                      ),
                    ],
                  ),
                )
              else
                ...filtered.map(
                  (log) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _logCard(isAr, log, muted, text),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context, bool isAr, Color muted, Color text) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isAr ? 'سجلات تدقيق الذكاء الاصطناعي' : 'AI audit logs',
          style: TextStyle(
            fontSize: context.isMobile ? 24 : 30,
            fontWeight: FontWeight.w700,
            color: text,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          isAr
              ? 'كل طلب حقيقي للمساعد الذكي مسجّل من /audit/ai مع الحالة وزمن الاستجابة.'
              : 'Every real assistant request from /audit/ai with status and latency.',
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
            if (_lastLoaded != null)
              PulseBadge(
                label: isAr
                    ? 'آخر تحديث ${DateFormat('HH:mm:ss').format(_lastLoaded!)}'
                    : 'Updated ${DateFormat('HH:mm:ss').format(_lastLoaded!)}',
                variant: PulseBadgeVariant.neutral,
              ),
          ],
        ),
      ],
    );
  }

  Widget _logCard(
    bool isAr,
    Map<String, dynamic> log,
    Color muted,
    Color text,
  ) {
    final status = log['execution_status']?.toString() ?? '—';
    final isOk =
        status.toUpperCase().contains('OK') ||
        status.toUpperCase().contains('SUCCESS') ||
        status.toUpperCase().contains('COMPLETED');
    final color = isOk ? AppColors.success : AppColors.rose;
    final createdAt = DateTime.tryParse(log['created_at']?.toString() ?? '');
    final latency = (log['latency_ms'] as num?)?.toInt();

    return PulseLiquidGlass(
      level: GlassLevel.subtle,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color.withAlpha(22),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: color.withAlpha(60)),
                ),
                child: Icon(
                  isOk ? LucideIcons.checkCircle2 : LucideIcons.xCircle,
                  size: 17,
                  color: color,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      log['tool_requested']?.toString() ??
                          (isAr ? 'طلب مساعد' : 'Assistant request'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: text,
                      ),
                    ),
                    Text(
                      '${log['user_email'] ?? (isAr ? 'مستخدم' : 'User')} • ${log['intent'] ?? '—'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 10.5, color: muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              PulseBadge(
                label: status,
                variant: isOk
                    ? PulseBadgeVariant.success
                    : PulseBadgeVariant.danger,
                fontSize: 9.5,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              _meta(
                LucideIcons.clock,
                createdAt == null
                    ? '—'
                    : DateFormat('HH:mm • dd/MM').format(createdAt.toLocal()),
                muted,
              ),
              _meta(
                LucideIcons.timer,
                latency == null ? '—' : '$latency ms',
                muted,
              ),
              _meta(LucideIcons.cpu, log['model']?.toString() ?? '—', muted),
              if (log['safety_result'] != null)
                _meta(
                  LucideIcons.shieldCheck,
                  log['safety_result'].toString(),
                  muted,
                ),
            ],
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

  Widget _filterChip(String label, String value) {
    return ChoiceChip(
      label: Text(label),
      selected: _statusFilter == value,
      onSelected: (_) => setState(() => _statusFilter = value),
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
}
