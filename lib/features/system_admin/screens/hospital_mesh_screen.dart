import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../../../core/widgets/dock_inset.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/pulse_badge.dart';
import '../../../core/widgets/pulse_liquid_glass.dart';

/// System-admin view of every hospital tenant in the platform.
///
/// The previous navigation item labelled "Hospital Mesh" pointed at the
/// appointments list, which was misleading and offered no way to create,
/// edit, or deactivate a hospital. This screen uses the real
/// `/hospitals` CRUD endpoints instead.
class HospitalMeshScreen extends ConsumerStatefulWidget {
  const HospitalMeshScreen({super.key});

  @override
  ConsumerState<HospitalMeshScreen> createState() => _HospitalMeshScreenState();
}

class _HospitalMeshScreenState extends ConsumerState<HospitalMeshScreen> {
  final ApiClient _api = ApiClient();
  final TextEditingController _search = TextEditingController();
  Timer? _debounce;

  List<Map<String, dynamic>> _hospitals = const [];
  bool _loading = true;
  String? _error;
  String _query = '';
  String? _busyId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final response = await _api.dio.get(
        ApiEndpoints.hospitals,
        queryParameters: {
          if (_query.trim().isNotEmpty) 'search': _query.trim(),
          'page_size': 100,
        },
      );
      final body = response.data;
      final data = body is Map && body['data'] != null ? body['data'] : body;
      final rawItems = data is Map ? data['items'] : data;
      if (!mounted) return;
      setState(() {
        _hospitals = rawItems is List
            ? rawItems
                  .whereType<Map>()
                  .map((item) => Map<String, dynamic>.from(item))
                  .toList()
            : const [];
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = _errorMessage(
          error,
          ref.read(isArabicProvider)
              ? 'تعذر تحميل شبكة المستشفيات.'
              : 'Unable to load the hospital mesh.',
        );
      });
    }
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      final next = value.trim();
      if (next == _query) return;
      setState(() => _query = next);
      _load();
    });
  }

  Future<void> _openEditor({Map<String, dynamic>? hospital}) async {
    final isAr = ref.read(isArabicProvider);
    final result = await showDialog<_HospitalDraft>(
      context: context,
      builder: (_) => _HospitalEditorDialog(
        hospital: hospital,
        isAr: isAr,
        isDark: Theme.of(context).brightness == Brightness.dark,
      ),
    );
    if (result == null || !mounted) return;

    setState(() => _busyId = hospital?['id']?.toString() ?? '__new__');
    try {
      final payload = result.toJson();
      if (hospital == null) {
        await _api.dio.post(ApiEndpoints.hospitals, data: payload);
      } else {
        final id = hospital['id']?.toString() ?? '';
        await _api.dio.put('${ApiEndpoints.hospitals}/$id', data: payload);
      }
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            hospital == null
                ? (isAr
                      ? 'تمت إضافة المستشفى إلى الشبكة.'
                      : 'Hospital added to the mesh.')
                : (isAr
                      ? 'تم حفظ بيانات المستشفى.'
                      : 'Hospital details saved.'),
          ),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _errorMessage(
              error,
              isAr ? 'تعذر حفظ بيانات المستشفى.' : 'Could not save the hospital.',
            ),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _deactivate(Map<String, dynamic> hospital) async {
    final isAr = ref.read(isArabicProvider);
    final name = hospital['name']?.toString() ?? '';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isAr ? 'تعطيل المستشفى' : 'Deactivate hospital'),
        content: Text(
          isAr
              ? 'سيتم إخفاء $name من الشبكة ومنع تسجيل الدخول إليه. هل تريد المتابعة؟'
              : '$name will be hidden from the mesh and sign-in will be blocked. Continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(isAr ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(isAr ? 'تعطيل' : 'Deactivate'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final id = hospital['id']?.toString() ?? '';
    setState(() => _busyId = id);
    try {
      await _api.dio.delete('${ApiEndpoints.hospitals}/$id');
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr ? 'تم تعطيل المستشفى.' : 'Hospital deactivated.',
          ),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _errorMessage(
              error,
              isAr
                  ? 'تعذر تعطيل المستشفى.'
                  : 'Could not deactivate the hospital.',
            ),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _busyId = null);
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
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isAr ? 'شبكة المستشفيات' : 'Hospital mesh',
                          style: TextStyle(
                            fontSize: context.isMobile ? 24 : 30,
                            fontWeight: FontWeight.w700,
                            color: text,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          isAr
                              ? 'إدارة المستأجرين والمستشفيات المسجلة على منصة PulseOps.'
                              : 'Manage every hospital tenant registered on PulseOps.',
                          style: TextStyle(fontSize: 13, color: muted),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            PulseBadge(
                              label: isAr
                                  ? '${_hospitals.length} مستشفى'
                                  : '${_hospitals.length} hospitals',
                              variant: PulseBadgeVariant.cyan,
                              icon: LucideIcons.building2,
                            ),
                            PulseBadge(
                              label: isAr ? 'بيانات حقيقية' : 'Live backend data',
                              variant: PulseBadgeVariant.success,
                              icon: LucideIcons.database,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton.icon(
                    onPressed: _busyId == null ? () => _openEditor() : null,
                    icon: const Icon(LucideIcons.plus, size: 17),
                    label: Text(isAr ? 'مستشفى جديد' : 'New hospital'),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _search,
                      onChanged: _onSearchChanged,
                      decoration: InputDecoration(
                        hintText: isAr
                            ? 'ابحث بالاسم أو الكود أو المدينة'
                            : 'Search by name, code or city',
                        prefixIcon: const Icon(LucideIcons.search, size: 18),
                        isDense: true,
                        suffixIcon: _loading
                            ? const Padding(
                                padding: EdgeInsets.all(12),
                                child: SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              )
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    tooltip: isAr ? 'تحديث' : 'Refresh',
                    onPressed: _loading ? null : _load,
                    icon: const Icon(LucideIcons.refreshCw, size: 19),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (_error != null) ...[
                _ErrorBanner(message: _error!, onRetry: _load, isAr: isAr),
                const SizedBox(height: 14),
              ],
              if (_loading && _hospitals.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 80),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (!_loading && _hospitals.isEmpty)
                _EmptyState(
                  isAr: isAr,
                  text: text,
                  muted: muted,
                  onAdd: () => _openEditor(),
                )
              else
                LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth >= 1100
                        ? 3
                        : constraints.maxWidth >= 720
                        ? 2
                        : 1;
                    final width =
                        (constraints.maxWidth - (columns - 1) * 12) / columns;
                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: _hospitals
                          .map(
                            (hospital) => SizedBox(
                              width: width,
                              child: _HospitalCard(
                                hospital: hospital,
                                isAr: isAr,
                                isDark: isDark,
                                text: text,
                                muted: muted,
                                busy:
                                    _busyId == hospital['id']?.toString(),
                                onEdit: () =>
                                    _openEditor(hospital: hospital),
                                onDeactivate: () => _deactivate(hospital),
                              ),
                            ),
                          )
                          .toList(),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _errorMessage(Object error, String fallback) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map) {
        final nested = data['error'];
        if (nested is Map && nested['message'] != null) {
          return nested['message'].toString();
        }
        if (data['detail'] != null) return data['detail'].toString();
      }
      if (error.response?.statusCode == 403) {
        return ref.read(isArabicProvider)
            ? 'ليست لديك صلاحية إدارة المستشفيات.'
            : 'You do not have permission to manage hospitals.';
      }
    }
    return fallback;
  }
}

class _HospitalCard extends StatelessWidget {
  final Map<String, dynamic> hospital;
  final bool isAr;
  final bool isDark;
  final Color text;
  final Color muted;
  final bool busy;
  final VoidCallback onEdit;
  final VoidCallback onDeactivate;

  const _HospitalCard({
    required this.hospital,
    required this.isAr,
    required this.isDark,
    required this.text,
    required this.muted,
    required this.busy,
    required this.onEdit,
    required this.onDeactivate,
  });

  @override
  Widget build(BuildContext context) {
    final name = hospital['name']?.toString() ?? '—';
    final code = hospital['code']?.toString() ?? '';
    final city = hospital['city']?.toString() ?? '';
    final address = hospital['address']?.toString() ?? '';
    final phone = hospital['phone']?.toString() ?? '';
    final active = hospital['is_active'] != false;
    final accent = active ? AppColors.emerald : AppColors.rose;

    return PulseLiquidGlass(
      level: GlassLevel.subtle,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accent.withAlpha(20),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: accent.withAlpha(50)),
                ),
                child: Icon(LucideIcons.building2, size: 20, color: accent),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: text,
                      ),
                    ),
                    Text(
                      code.isEmpty ? '—' : code,
                      style: TextStyle(
                        fontSize: 10.5,
                        letterSpacing: 0.5,
                        color: muted,
                      ),
                    ),
                  ],
                ),
              ),
              PulseBadge(
                label: active
                    ? (isAr ? 'نشط' : 'Active')
                    : (isAr ? 'معطل' : 'Inactive'),
                variant: active
                    ? PulseBadgeVariant.success
                    : PulseBadgeVariant.danger,
                fontSize: 9.5,
              ),
            ],
          ),
          const SizedBox(height: 12),
          _line(LucideIcons.mapPin, city.isEmpty ? address : '$city • $address'),
          _line(LucideIcons.phone, phone),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: busy ? null : onEdit,
                  icon: const Icon(LucideIcons.pencil, size: 15),
                  label: Text(isAr ? 'تعديل' : 'Edit'),
                ),
              ),
              if (active) ...[
                const SizedBox(width: 8),
                IconButton(
                  tooltip: isAr ? 'تعطيل المستشفى' : 'Deactivate hospital',
                  onPressed: busy ? null : onDeactivate,
                  icon: busy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(
                          LucideIcons.powerOff,
                          size: 18,
                          color: AppColors.error,
                        ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _line(IconData icon, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        children: [
          Icon(icon, size: 13, color: muted),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              value.trim().isEmpty ? (isAr ? 'غير مسجل' : 'Not set') : value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11, color: muted),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final bool isAr;
  final Color text;
  final Color muted;
  final VoidCallback onAdd;

  const _EmptyState({
    required this.isAr,
    required this.text,
    required this.muted,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    return PulseLiquidGlass(
      level: GlassLevel.subtle,
      padding: const EdgeInsets.all(30),
      child: Column(
        children: [
          const Icon(
            LucideIcons.building2,
            size: 40,
            color: AppColors.aqua,
          ),
          const SizedBox(height: 10),
          Text(
            isAr ? 'لا توجد مستشفيات مطابقة.' : 'No matching hospitals.',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: text,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            isAr
                ? 'أضف مستشفى جديدًا لبدء استقبال المواعيد والطوابير.'
                : 'Add a hospital to start receiving appointments and queues.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11.5, color: muted),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: onAdd,
            icon: const Icon(LucideIcons.plus, size: 16),
            label: Text(isAr ? 'إضافة مستشفى' : 'Add hospital'),
          ),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  final bool isAr;

  const _ErrorBanner({
    required this.message,
    required this.onRetry,
    required this.isAr,
  });

  @override
  Widget build(BuildContext context) {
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
}

class _HospitalDraft {
  final String name;
  final String code;
  final String address;
  final String city;
  final String phone;
  final String email;
  final String timezone;
  final bool active;
  final bool walkinEnabled;
  final int reminderHours;
  final int checkinWindowMinutes;

  const _HospitalDraft({
    required this.name,
    required this.code,
    required this.address,
    required this.city,
    required this.phone,
    required this.email,
    required this.timezone,
    required this.active,
    required this.walkinEnabled,
    required this.reminderHours,
    required this.checkinWindowMinutes,
  });

  Map<String, dynamic> toJson() => {
    'name': name,
    'code': code,
    'address': address.isEmpty ? null : address,
    'city': city.isEmpty ? null : city,
    'phone': phone.isEmpty ? null : phone,
    'email': email.isEmpty ? null : email,
    'timezone': timezone.isEmpty ? 'UTC' : timezone,
    'is_active': active,
    'settings': {
      'walkin_enabled': walkinEnabled,
      'reminder_hours': reminderHours,
      'checkin_window_minutes': checkinWindowMinutes,
    },
  };
}

class _HospitalEditorDialog extends StatefulWidget {
  final Map<String, dynamic>? hospital;
  final bool isAr;
  final bool isDark;

  const _HospitalEditorDialog({
    required this.hospital,
    required this.isAr,
    required this.isDark,
  });

  @override
  State<_HospitalEditorDialog> createState() => _HospitalEditorDialogState();
}

class _HospitalEditorDialogState extends State<_HospitalEditorDialog> {
  late final TextEditingController _name;
  late final TextEditingController _code;
  late final TextEditingController _city;
  late final TextEditingController _address;
  late final TextEditingController _phone;
  late final TextEditingController _email;
  late final TextEditingController _timezone;
  late final TextEditingController _reminderHours;
  late final TextEditingController _checkinWindow;
  late bool _active;
  late bool _walkinEnabled;
  String? _error;

  bool get _isEdit => widget.hospital != null;

  @override
  void initState() {
    super.initState();
    final h = widget.hospital ?? const <String, dynamic>{};
    final settings = h['settings'] is Map
        ? Map<String, dynamic>.from(h['settings'] as Map)
        : const <String, dynamic>{};
    _name = TextEditingController(text: h['name']?.toString() ?? '');
    _code = TextEditingController(text: h['code']?.toString() ?? '');
    _city = TextEditingController(text: h['city']?.toString() ?? '');
    _address = TextEditingController(text: h['address']?.toString() ?? '');
    _phone = TextEditingController(text: h['phone']?.toString() ?? '');
    _email = TextEditingController(text: h['email']?.toString() ?? '');
    _timezone = TextEditingController(
      text: h['timezone']?.toString() ?? 'Africa/Cairo',
    );
    _reminderHours = TextEditingController(
      text: '${settings['reminder_hours'] ?? 2}',
    );
    _checkinWindow = TextEditingController(
      text: '${settings['checkin_window_minutes'] ?? 120}',
    );
    _active = h['is_active'] != false;
    _walkinEnabled = settings['walkin_enabled'] != false;
  }

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    _city.dispose();
    _address.dispose();
    _phone.dispose();
    _email.dispose();
    _timezone.dispose();
    _reminderHours.dispose();
    _checkinWindow.dispose();
    super.dispose();
  }

  void _submit() {
    final isAr = widget.isAr;
    final name = _name.text.trim();
    final code = _code.text.trim();
    if (name.length < 2) {
      setState(() => _error = isAr ? 'أدخل اسم المستشفى.' : 'Enter a hospital name.');
      return;
    }
    if (!_isEdit && code.length < 3) {
      setState(
        () => _error = isAr
            ? 'كود المستشفى يجب أن يكون 3 أحرف على الأقل.'
            : 'The hospital code must be at least 3 characters.',
      );
      return;
    }
    final reminder = int.tryParse(_reminderHours.text.trim());
    final window = int.tryParse(_checkinWindow.text.trim());
    if (reminder == null || reminder < 0 || reminder > 72) {
      setState(
        () => _error = isAr
            ? 'أدخل عدد ساعات تذكير صحيحًا (0 إلى 72).'
            : 'Enter a valid reminder window (0 to 72 hours).',
      );
      return;
    }
    if (window == null || window < 0 || window > 1440) {
      setState(
        () => _error = isAr
            ? 'أدخل نافذة تسجيل وصول صحيحة (0 إلى 1440 دقيقة).'
            : 'Enter a valid check-in window (0 to 1440 minutes).',
      );
      return;
    }
    Navigator.of(context).pop(
      _HospitalDraft(
        name: name,
        code: code,
        address: _address.text.trim(),
        city: _city.text.trim(),
        phone: _phone.text.trim(),
        email: _email.text.trim(),
        timezone: _timezone.text.trim(),
        active: _active,
        walkinEnabled: _walkinEnabled,
        reminderHours: reminder,
        checkinWindowMinutes: window,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.isAr;
    return AlertDialog(
      backgroundColor: widget.isDark ? AppColors.darkCard : Colors.white,
      title: Text(
        _isEdit
            ? (isAr ? 'تعديل المستشفى' : 'Edit hospital')
            : (isAr ? 'مستشفى جديد' : 'New hospital'),
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
      ),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _name,
                decoration: InputDecoration(
                  labelText: isAr ? 'اسم المستشفى' : 'Hospital name',
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _code,
                enabled: !_isEdit,
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(
                  labelText: isAr ? 'كود المستشفى' : 'Hospital code',
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _city,
                      decoration: InputDecoration(
                        labelText: isAr ? 'المدينة' : 'City',
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _phone,
                      textDirection: TextDirection.ltr,
                      decoration: InputDecoration(
                        labelText: isAr ? 'الهاتف' : 'Phone',
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _address,
                decoration: InputDecoration(
                  labelText: isAr ? 'العنوان' : 'Address',
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _email,
                      textDirection: TextDirection.ltr,
                      decoration: InputDecoration(
                        labelText: isAr ? 'البريد الإلكتروني' : 'Email',
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _timezone,
                      textDirection: TextDirection.ltr,
                      decoration: InputDecoration(
                        labelText: isAr ? 'المنطقة الزمنية' : 'Timezone',
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _reminderHours,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: isAr
                            ? 'تذكير قبل الموعد (ساعة)'
                            : 'Reminder before (hours)',
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _checkinWindow,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: isAr
                            ? 'نافذة تسجيل الوصول (دقيقة)'
                            : 'Check-in window (minutes)',
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _walkinEnabled,
                onChanged: (value) => setState(() => _walkinEnabled = value),
                title: Text(
                  isAr ? 'السماح بالوصول بدون موعد' : 'Allow walk-in arrivals',
                  style: const TextStyle(fontSize: 12.5),
                ),
              ),
              if (_isEdit)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _active,
                  onChanged: (value) => setState(() => _active = value),
                  title: Text(
                    isAr ? 'المستشفى نشط' : 'Hospital is active',
                    style: const TextStyle(fontSize: 12.5),
                  ),
                ),
              if (_error != null) ...[
                const SizedBox(height: 6),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    _error!,
                    style: const TextStyle(
                      color: AppColors.error,
                      fontSize: 11.5,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(isAr ? 'إلغاء' : 'Cancel'),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(isAr ? 'حفظ' : 'Save'),
        ),
      ],
    );
  }
}
