import 'dart:convert';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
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
import '../../../core/widgets/barcode_check_in_sheet.dart';
import '../../../core/widgets/pulse_badge.dart';
import '../../../core/widgets/pulse_liquid_glass.dart';
import '../../auth/providers/auth_provider.dart';
import '../../engagement/providers/engagement_providers.dart';
import '../../engagement/widgets/vitals_dialog.dart';
import '../../queue/providers/live_queue_provider.dart';

class ReceptionistDashboardScreen extends ConsumerStatefulWidget {
  const ReceptionistDashboardScreen({super.key});

  @override
  ConsumerState<ReceptionistDashboardScreen> createState() =>
      _ReceptionistDashboardScreenState();
}

class _ReceptionistDashboardScreenState
    extends ConsumerState<ReceptionistDashboardScreen> {
  final ApiClient _api = ApiClient();

  DateTime _selectedDate = DateTime.now();
  List<Map<String, dynamic>> _appointments = const [];
  bool _appointmentsLoading = true;
  String? _appointmentsError;
  String? _busyAppointmentId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final queue = ref.read(liveQueueProvider.notifier);
      queue.refresh();
      queue.startAutoRefresh();
    });
    _loadAppointments();
  }

  Future<void> _loadAppointments() async {
    setState(() {
      _appointmentsLoading = true;
      _appointmentsError = null;
    });
    try {
      final response = await _api.dio.get(
        ApiEndpoints.appointments,
        queryParameters: {
          'date': DateFormat('yyyy-MM-dd').format(_selectedDate),
          'page_size': 100,
        },
      );
      final body = response.data;
      final data = body is Map && body['data'] != null ? body['data'] : body;
      final rawItems = data is Map ? data['items'] : data;
      if (!mounted) return;
      setState(() {
        _appointments = rawItems is List
            ? rawItems
                  .whereType<Map>()
                  .map((item) => Map<String, dynamic>.from(item))
                  .toList()
            : const [];
        _appointmentsLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _appointmentsLoading = false;
        _appointmentsError = _errorMessage(
          error,
          ref.read(isArabicProvider)
              ? 'تعذر تحميل مواعيد اليوم من الخادم.'
              : 'Could not load today’s appointments from the server.',
        );
      });
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 90)),
    );
    if (picked == null) return;
    setState(() => _selectedDate = picked);
    await _loadAppointments();
  }

  Future<void> _checkIn(Map<String, dynamic> appointment) async {
    final id = appointment['id']?.toString();
    if (id == null || id.isEmpty || _busyAppointmentId != null) return;
    setState(() => _busyAppointmentId = id);
    try {
      await _api.dio.post(
        '${ApiEndpoints.appointments}/$id/check-in',
        data: {'force': false},
      );
      if (!mounted) return;
      final isAr = ref.read(isArabicProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'تم تسجيل وصول المريض وإضافته إلى الطابور.'
                : 'Patient checked in and added to the queue.',
          ),
          backgroundColor: AppColors.emerald,
        ),
      );
      await ref.read(liveQueueProvider.notifier).refresh(silent: true);
      await _loadAppointments();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_errorMessage(error, 'تعذر تسجيل وصول المريض.')),
        ),
      );
    } finally {
      if (mounted) setState(() => _busyAppointmentId = null);
    }
  }

  Future<void> _collectPayment(Map<String, dynamic> appointment) async {
    final id = appointment['id']?.toString();
    if (id == null || id.isEmpty || _busyAppointmentId != null) return;
    final isAr = ref.read(isArabicProvider);
    final payment = appointment['payment'];
    final amountValue = payment is Map
        ? (payment['amount'] as num?)?.toDouble()
        : null;
    final currency = payment is Map
        ? payment['currency']?.toString() ?? 'EGP'
        : 'EGP';
    final amountLabel = amountValue == null
        ? (isAr ? 'قيمة الكشف' : 'consultation fee')
        : '${amountValue.toStringAsFixed(2)} ${isAr ? 'جنيه' : currency}';
    final method = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isAr ? 'تحصيل الدفع' : 'Collect payment'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isAr
                  ? 'المبلغ المستحق: $amountLabel'
                  : 'Amount due: $amountLabel',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              isAr
                  ? 'اختر طريقة التحصيل. سيتم إشعار المريض فور تسجيل الدفع.'
                  : 'Choose how the desk collected the fee. The patient is notified immediately.',
              style: const TextStyle(fontSize: 11.5, height: 1.5),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(isAr ? 'تراجع' : 'Cancel'),
          ),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(ctx).pop('CARD'),
            icon: const Icon(LucideIcons.creditCard, size: 15),
            label: Text(isAr ? 'بطاقة' : 'Card'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.of(ctx).pop('CASH'),
            icon: const Icon(LucideIcons.banknote, size: 15),
            label: Text(isAr ? 'نقداً' : 'Cash'),
          ),
        ],
      ),
    );
    if (method == null || !mounted) return;
    setState(() => _busyAppointmentId = id);
    try {
      await _api.dio.post(
        ApiEndpoints.appointmentCollectPayment(id),
        data: {'method': method},
      );
      await _loadAppointments();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'تم تسجيل الدفع وإشعار المريض.'
                : 'Payment collected and the patient was notified.',
          ),
          backgroundColor: AppColors.emerald,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _errorMessage(
              error,
              isAr ? 'تعذر تحصيل الدفع.' : 'Could not collect the payment.',
            ),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _busyAppointmentId = null);
    }
  }

  Future<void> _runAppointmentAction(
    Map<String, dynamic> appointment,
    String action,
  ) async {
    final id = appointment['id']?.toString();
    if (id == null || id.isEmpty || _busyAppointmentId != null) return;
    final isAr = ref.read(isArabicProvider);
    final labels = {
      'confirm': isAr ? 'تأكيد الموعد' : 'Confirm appointment',
      'no-show': isAr ? 'تسجيل عدم الحضور' : 'Mark no-show',
      'cancel': isAr ? 'إلغاء الموعد' : 'Cancel appointment',
    };
    final label = labels[action] ?? action;

    if (action == 'no-show' || action == 'cancel') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(label),
          content: Text(
            action == 'cancel'
                ? (isAr
                      ? 'سيتم إلغاء الموعد واسترداد المبلغ المدفوع تلقائياً بنفس طريقة الدفع عند الحاجة. هل تريد المتابعة؟'
                      : 'The appointment will be cancelled and any paid amount refunded automatically to the original payment method. Continue?')
                : (isAr
                      ? 'سيتم تسجيل المريض كعدم حضور وإلغاء دوره في الطابور. هل تريد المتابعة؟'
                      : 'The patient will be marked as a no-show and their queue entry released. Continue?'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(isAr ? 'تراجع' : 'Keep'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.error),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(isAr ? 'تأكيد' : 'Confirm'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    setState(() => _busyAppointmentId = id);
    try {
      if (action == 'cancel') {
        await _api.dio.post(
          '${ApiEndpoints.appointments}/$id/cancel',
          data: {'reason': 'Reception cancellation'},
        );
      } else {
        await _api.dio.post(
          '${ApiEndpoints.appointments}/$id/$action',
          data: action == 'confirm' ? null : {'force': false},
        );
      }
      await Future.wait([
        _loadAppointments(),
        ref.read(liveQueueProvider.notifier).refresh(silent: true),
      ]);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr ? 'تم تنفيذ: $label' : 'Done: $label',
          ),
          backgroundColor: AppColors.emerald,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _errorMessage(
              error,
              isAr ? 'تعذر تحديث حالة الموعد.' : 'Could not update the appointment.',
            ),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _busyAppointmentId = null);
    }
  }

  Future<void> _recordVitals(Map<String, dynamic> appointment) async {
    final id = appointment['id']?.toString();
    if (id == null || id.isEmpty) return;
    final patient = appointment['patient'];
    final name = patient is Map
        ? patient['name']?.toString() ?? (ref.read(isArabicProvider) ? 'مريض' : 'Patient')
        : (ref.read(isArabicProvider) ? 'مريض' : 'Patient');
    final saved = await showVitalsDialog(
      context,
      ref,
      appointmentId: id,
      patientName: name,
    );
    if (!saved || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ref.read(isArabicProvider)
              ? 'تم حفظ العلامات الحيوية وإتاحتها للطبيب.'
              : 'Vitals saved and shared with the doctor.',
        ),
        backgroundColor: AppColors.emerald,
      ),
    );
  }

  Future<void> _updateJourney(Map<String, dynamic> appointment) async {
    final id = appointment['id']?.toString();
    if (id == null || id.isEmpty) return;
    final patient = appointment['patient'];
    final patientName = patient is Map
        ? patient['name']?.toString() ?? ''
        : '';
    final location = TextEditingController(
      text: appointment['clinic'] is Map
          ? (appointment['clinic'] as Map)['name']?.toString() ?? ''
          : '',
    );
    final note = TextEditingController();
    var eventType = 'TRANSFER';
    final isAr = ref.read(isArabicProvider);

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            isAr ? 'تحديث موقع المريض' : 'Update patient location',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (patientName.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        patientName,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  DropdownButtonFormField<String>(
                    value: eventType,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: isAr ? 'نوع التحديث' : 'Event type',
                      isDense: true,
                    ),
                    items: [
                      DropdownMenuItem(
                        value: 'TRANSFER',
                        child: Text(isAr ? 'نقل إلى قسم' : 'Transfer'),
                      ),
                      DropdownMenuItem(
                        value: 'PHARMACY',
                        child: Text(isAr ? 'توجه للصيدلية' : 'Went to pharmacy'),
                      ),
                      DropdownMenuItem(
                        value: 'LAB',
                        child: Text(isAr ? 'توجه للمعمل' : 'Went to lab'),
                      ),
                      DropdownMenuItem(
                        value: 'LEFT_CLINIC',
                        child: Text(isAr ? 'غادر العيادة' : 'Left the clinic'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() => eventType = value);
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: location,
                    decoration: InputDecoration(
                      labelText: isAr ? 'الموقع الحالي' : 'Current location',
                      hintText: isAr ? 'مثال: المعمل - الدور الثاني' : 'e.g. Lab, 2nd floor',
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: note,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: isAr ? 'ملاحظة للمريض (اختياري)' : 'Patient note (optional)',
                      isDense: true,
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(isAr ? 'إلغاء' : 'Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.teal,
                foregroundColor: Colors.white,
              ),
              child: Text(isAr ? 'حفظ التحديث' : 'Save update'),
            ),
          ],
        ),
      ),
    );
    if (saved != true) {
      location.dispose();
      note.dispose();
      return;
    }
    try {
      await ref.read(engagementApiProvider).addJourneyEvent(
            appointmentId: id,
            eventType: eventType,
            location: location.text.trim(),
            note: note.text.trim(),
          );
      ref.invalidate(journeyProvider(id));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'تم تحديث رحلة المريض وإشعاره.'
                : 'Patient journey updated and the patient was notified.',
          ),
          backgroundColor: AppColors.emerald,
        ),
      );
    } on EngagementException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    } finally {
      location.dispose();
      note.dispose();
    }
  }

  Future<void> _openBarcodeSheet(bool isAr) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => BarcodeCheckInSheet(isAr: isAr),
    );
    if (!mounted) return;
    await ref.read(liveQueueProvider.notifier).refresh(silent: true);
    await _loadAppointments();
  }

  Future<void> _openWalkInDialog(bool isAr, LiveQueueState queue) async {
    final departments = <String, String>{};
    for (final appointment in _appointments) {
      final department = appointment['department'];
      if (department is Map) {
        final id = department['id']?.toString();
        final name = department['name']?.toString();
        if (id != null && id.isNotEmpty && name != null && name.isNotEmpty) {
          departments[id] = name;
        }
      }
    }
    for (final department in queue.departments) {
      if (department.id.isNotEmpty && department.name.isNotEmpty) {
        departments[department.id] = department.name;
      }
    }

    // The live queue only contains departments with active entries. On a quiet
    // day that is empty, so load the hospital catalogue before giving up.
    if (departments.isEmpty) {
      final hospitalId = ref.read(authProvider).user?.hospitalId;
      if (hospitalId != null && hospitalId.isNotEmpty) {
        try {
          final response = await _api.dio.get(
            ApiEndpoints.departments,
            queryParameters: {'hospital_id': hospitalId},
          );
          final body = response.data;
          final data = body is Map && body['data'] != null
              ? body['data']
              : body;
          final rawItems = data is Map ? data['items'] : data;
          if (rawItems is List) {
            for (final item in rawItems.whereType<Map>()) {
              final id = item['id']?.toString();
              final name = item['name']?.toString();
              if (id != null &&
                  id.isNotEmpty &&
                  name != null &&
                  name.isNotEmpty) {
                departments[id] = name;
              }
            }
          }
        } catch (_) {
          // Fall through to the localized empty-state message.
        }
      }
    }

    if (!mounted) return;
    if (departments.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'لا توجد أقسام متاحة من الخادم لتسجيل وصول جديد الآن.'
                : 'No departments available from the server for a walk-in.',
          ),
        ),
      );
      return;
    }

    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    String selectedDepartmentId = departments.keys.first;
    String? dialogError;
    bool submitting = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          Future<void> submit() async {
            final name = nameController.text.trim();
            final phone = phoneController.text.trim();
            if (name.length < 2 || phone.length < 5) {
              setDialogState(
                () => dialogError = isAr
                    ? 'أدخل الاسم ورقم الهاتف بشكل صحيح.'
                    : 'Enter a valid name and phone number.',
              );
              return;
            }
            setDialogState(() {
              submitting = true;
              dialogError = null;
            });
            try {
              await _api.dio.post(
                ApiEndpoints.walkIn,
                data: {
                  'department_id': selectedDepartmentId,
                  'patient': {'full_name': name, 'phone': phone},
                },
              );
              if (!dialogContext.mounted) return;
              Navigator.of(dialogContext).pop();
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    isAr
                        ? 'تم تسجيل المريض في طابور القسم بنجاح.'
                        : 'Walk-in registered in the department queue.',
                  ),
                  backgroundColor: AppColors.emerald,
                ),
              );
              await ref.read(liveQueueProvider.notifier).refresh(silent: true);
            } catch (error) {
              if (!dialogContext.mounted) return;
              setDialogState(() {
                submitting = false;
                dialogError = _errorMessage(
                  error,
                  isAr
                      ? 'تعذر تسجيل الوصول الجديد.'
                      : 'Could not register the walk-in.',
                );
              });
            }
          }

          return AlertDialog(
            title: Text(isAr ? 'تسجيل وصول جديد' : 'New walk-in'),
            content: SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: InputDecoration(
                      labelText: isAr ? 'اسم المريض' : 'Patient name',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    textDirection: ui.TextDirection.ltr,
                    decoration: InputDecoration(
                      labelText: isAr ? 'رقم الهاتف' : 'Phone number',
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: selectedDepartmentId,
                    decoration: InputDecoration(
                      labelText: isAr ? 'القسم' : 'Department',
                    ),
                    items: departments.entries
                        .map(
                          (entry) => DropdownMenuItem(
                            value: entry.key,
                            child: Text(entry.value),
                          ),
                        )
                        .toList(),
                    onChanged: submitting
                        ? null
                        : (value) {
                            if (value != null) {
                              setDialogState(
                                () => selectedDepartmentId = value,
                              );
                            }
                          },
                  ),
                  if (dialogError != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      dialogError!,
                      style: const TextStyle(
                        color: AppColors.rose,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: submitting
                    ? null
                    : () => Navigator.of(dialogContext).pop(),
                child: Text(isAr ? 'إلغاء' : 'Cancel'),
              ),
              FilledButton(
                onPressed: submitting ? null : submit,
                child: submitting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(isAr ? 'تسجيل' : 'Register'),
              ),
            ],
          );
        },
      ),
    );

    nameController.dispose();
    phoneController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final queue = ref.watch(liveQueueProvider);
    final muted = isDark
        ? AppColors.textDarkSecondary
        : AppColors.textLightSecondary;
    final text = isDark
        ? AppColors.textDarkPrimary
        : AppColors.textLightPrimary;
    final isToday = _isSameDay(_selectedDate, DateTime.now());
    final activeEntries = queue.entries
        .where((entry) => entry.isActive)
        .toList();

    return LiquidGlassBackground(
      child: RefreshIndicator(
        onRefresh: () async {
          await Future.wait([
            _loadAppointments(),
            ref.read(liveQueueProvider.notifier).refresh(),
          ]);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(
            horizontal: context.isMobile ? 16 : 28,
            vertical: context.isMobile ? 20 : 28,
          ).copyWith(bottom: (context.isMobile ? 20 : 28) + dockInset(context)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _header(context, isAr, queue, muted, text, isToday),
              const SizedBox(height: 18),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _kpi(
                    isAr ? 'مواعيد اليوم' : 'Appointments',
                    '${_appointments.length}',
                    AppColors.pulseBlue,
                    LucideIcons.calendarCheck,
                  ),
                  _kpi(
                    isAr ? 'تم وصولهم' : 'Checked in',
                    '${_appointments.where((a) => a['status'] == 'ARRIVED' || a['status'] == 'WAITING' || a['status'] == 'IN_CONSULTATION').length}',
                    AppColors.success,
                    LucideIcons.userCheck,
                  ),
                  _kpi(
                    isAr ? 'في الانتظار' : 'Waiting',
                    '${activeEntries.where((e) => e.status == 'WAITING').length}',
                    AppColors.amber,
                    LucideIcons.hourglass,
                  ),
                  _kpi(
                    isAr ? 'داخل الخدمة' : 'In service',
                    '${activeEntries.where((e) => e.status == 'IN_SERVICE').length}',
                    AppColors.electricCyan,
                    LucideIcons.stethoscope,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              if (queue.error != null) ...[
                _errorBanner(
                  queue.error!,
                  isAr,
                  () => ref.read(liveQueueProvider.notifier).refresh(),
                ),
                const SizedBox(height: 14),
              ],
              if (context.isDesktop)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 7,
                      child: _appointmentsPanel(
                        isAr,
                        isToday,
                        muted,
                        text,
                        queue,
                      ),
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      flex: 4,
                      child: _queuePanel(isAr, queue, muted, text),
                    ),
                  ],
                )
              else ...[
                _appointmentsPanel(isAr, isToday, muted, text, queue),
                const SizedBox(height: 16),
                _queuePanel(isAr, queue, muted, text),
              ],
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
    Color muted,
    Color text,
    bool isToday,
  ) {
    return Column(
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
                    isAr ? 'استقبال المرضى' : 'Patient reception',
                    style: TextStyle(
                      fontSize: context.isMobile ? 24 : 30,
                      fontWeight: FontWeight.w700,
                      color: text,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    isAr
                        ? 'المواعيد والطوابير من الخادم مباشرة. سجّل الوصول أو أضف حالة جديدة.'
                        : 'Appointments and queues straight from the server. Check in or add a walk-in.',
                    style: TextStyle(fontSize: 13, color: muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            IconButton.filledTonal(
              tooltip: isAr ? 'تحديث' : 'Refresh',
              onPressed: () async {
                await Future.wait([
                  _loadAppointments(),
                  ref.read(liveQueueProvider.notifier).refresh(),
                ]);
              },
              icon: const Icon(LucideIcons.refreshCw, size: 19),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            PulseBadge(
              label: isAr ? 'بيانات حقيقية' : 'Live backend data',
              variant: PulseBadgeVariant.success,
              icon: LucideIcons.database,
            ),
            OutlinedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(LucideIcons.calendarDays, size: 16),
              label: Text(DateFormat('dd/MM/yyyy').format(_selectedDate)),
            ),
            if (!isToday)
              Text(
                isAr
                    ? 'تسجيل الوصول متاح لمواعيد اليوم فقط.'
                    : 'Check-in is available for today only.',
                style: const TextStyle(fontSize: 11, color: AppColors.amber),
              ),
            FilledButton.icon(
              onPressed: () => context.push('/book'),
              icon: const Icon(LucideIcons.calendarPlus, size: 16),
              label: Text(isAr ? 'حجز موعد لمريض' : 'Book for patient'),
            ),
            FilledButton.tonalIcon(
              onPressed: () => context.push('/book?self=1'),
              icon: const Icon(LucideIcons.badgePercent, size: 16),
              label: Text(isAr ? 'كشفي بخصم 50%' : 'My check-up 50%'),
            ),
            FilledButton.icon(
              onPressed: () => _openBarcodeSheet(isAr),
              icon: const Icon(LucideIcons.qrCode, size: 16),
              label: Text(isAr ? 'مسح QR المريض' : 'Scan patient QR'),
            ),
            FilledButton.tonalIcon(
              onPressed: () => _openWalkInDialog(isAr, queue),
              icon: const Icon(LucideIcons.userPlus, size: 16),
              label: Text(isAr ? 'وصول جديد' : 'Walk-in'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _appointmentsPanel(
    bool isAr,
    bool isToday,
    Color muted,
    Color text,
    LiveQueueState queue,
  ) {
    return PulseLiquidGlass(
      level: GlassLevel.medium,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                LucideIcons.calendarDays,
                size: 18,
                color: AppColors.pulseBlue,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isAr
                      ? 'مواعيد ${DateFormat('dd/MM/yyyy').format(_selectedDate)} (${_appointments.length})'
                      : 'Appointments ${DateFormat('dd/MM/yyyy').format(_selectedDate)} (${_appointments.length})',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: text,
                  ),
                ),
              ),
              IconButton(
                tooltip: isAr ? 'تحديث المواعيد' : 'Refresh appointments',
                onPressed: _appointmentsLoading ? null : _loadAppointments,
                icon: _appointmentsLoading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(LucideIcons.refreshCw, size: 17),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (_appointmentsError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                _appointmentsError!,
                style: const TextStyle(color: AppColors.rose, fontSize: 12),
              ),
            ),
          if (_appointmentsLoading && _appointments.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_appointments.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                isAr
                    ? 'لا توجد مواعيد مسجلة في هذا اليوم.'
                    : 'No appointments booked for this day.',
                style: TextStyle(fontSize: 12, color: muted),
              ),
            )
          else
            ..._appointments.map(
              (appointment) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _appointmentRow(isAr, appointment, isToday, muted, text),
              ),
            ),
        ],
      ),
    );
  }

  Widget _appointmentRow(
    bool isAr,
    Map<String, dynamic> appointment,
    bool isToday,
    Color muted,
    Color text,
  ) {
    final patient = appointment['patient'];
    final doctor = appointment['doctor'];
    final department = appointment['department'];
    final patientName = patient is Map ? patient['name']?.toString() ?? '' : '';
    final patientPhone = patient is Map
        ? patient['phone']?.toString() ?? ''
        : '';
    final doctorName = doctor is Map ? doctor['name']?.toString() ?? '' : '';
    final departmentName = department is Map
        ? department['name']?.toString() ?? ''
        : '';
    final status = appointment['status']?.toString() ?? '—';
    final startTime = appointment['start_time']?.toString() ?? '—';
    final canCheckIn = isToday && (status == 'BOOKED' || status == 'CONFIRMED');
    final isCheckedIn =
        isToday &&
        (status == 'ARRIVED' ||
            status == 'WAITING' ||
            status == 'IN_CONSULTATION');
    final isBusy = _busyAppointmentId == appointment['id']?.toString();
    final canConfirm = status == 'BOOKED';
    final canNoShow =
        isToday && (status == 'BOOKED' || status == 'CONFIRMED');
    final canCancel = !const {
      'CANCELLED',
      'COMPLETED',
      'NO_SHOW',
    }.contains(status);
    final payment = appointment['payment'];
    final paymentStatus = payment is Map
        ? payment['status']?.toString().toUpperCase() ?? ''
        : '';
    final paymentMethod = payment is Map
        ? payment['method']?.toString().toUpperCase() ?? ''
        : '';
    final paymentAmount = payment is Map
        ? (payment['amount'] as num?)?.toDouble()
        : null;
    final canCollect =
        canCancel &&
        paymentStatus != 'PAID' &&
        paymentStatus != 'REFUNDED' &&
        paymentStatus != 'REFUND_PENDING';
    final paymentLabel = paymentStatus == 'PAID'
        ? (isAr ? 'مدفوع' : 'Paid')
        : paymentStatus == 'REFUND_PENDING'
        ? (isAr ? 'استرداد قيد التنفيذ' : 'Refund pending')
        : paymentMethod == 'STRIPE'
        ? (isAr ? 'دفع أونلاين معلّق' : 'Online unpaid')
        : (isAr ? 'غير مدفوع' : 'Unpaid');

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: (canCheckIn ? AppColors.amber : AppColors.pulseBlue).withAlpha(
          12,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: (canCheckIn ? AppColors.amber : AppColors.pulseBlue).withAlpha(
            40,
          ),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.pulseBlue.withAlpha(22),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              startTime.length >= 5 ? startTime.substring(0, 5) : startTime,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.pulseBlue,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        patientName.isEmpty
                            ? (isAr ? 'مريض' : 'Patient')
                            : patientName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: text,
                        ),
                      ),
                    ),
                    PulseBadge(
                      label: _statusLabel(status, isAr),
                      variant: _statusVariant(status),
                      fontSize: 9.5,
                    ),
                    const SizedBox(width: 4),
                    PulseBadge(
                      label: paymentLabel,
                      variant: paymentStatus == 'PAID'
                          ? PulseBadgeVariant.success
                          : PulseBadgeVariant.warning,
                      fontSize: 9.5,
                      showDot: false,
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${departmentName.isEmpty ? '—' : departmentName} • ${doctorName.isEmpty ? (isAr ? 'طبيب غير محدد' : 'Unassigned') : doctorName}${patientPhone.isEmpty ? '' : ' • $patientPhone'}${paymentAmount != null && paymentAmount > 0 ? ' • ${paymentAmount.toStringAsFixed(0)} ${isAr ? 'جنيه' : 'EGP'}' : ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 10.5, color: muted),
                ),
              ],
            ),
          ),
          if (canCheckIn) ...[
            const SizedBox(width: 6),
            isBusy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : FilledButton.icon(
                    onPressed: () => _checkIn(appointment),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.amber.withAlpha(26),
                      foregroundColor: AppColors.amber,
                      minimumSize: Size.zero,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 7,
                      ),
                      side: BorderSide(color: AppColors.amber.withAlpha(70)),
                    ),
                    icon: const Icon(LucideIcons.userCheck, size: 13),
                    label: Text(
                      isAr ? 'وصول' : 'In',
                      style: const TextStyle(fontSize: 10),
                    ),
                  ),
          ],
          if (isCheckedIn || canConfirm || canNoShow || canCancel || canCollect) ...[
            PopupMenuButton<String>(
              tooltip: isAr ? 'إجراءات الموعد' : 'Appointment actions',
              enabled: !isBusy,
              icon: const Icon(LucideIcons.moreVertical, size: 18),
              onSelected: (value) {
                switch (value) {
                  case 'vitals':
                    _recordVitals(appointment);
                    break;
                  case 'journey':
                    _updateJourney(appointment);
                    break;
                  case 'collect-payment':
                    _collectPayment(appointment);
                    break;
                  case 'confirm':
                  case 'no-show':
                  case 'cancel':
                    _runAppointmentAction(appointment, value);
                    break;
                }
              },
              itemBuilder: (context) => [
                if (isCheckedIn)
                  PopupMenuItem(
                    value: 'vitals',
                    child: _menuRow(
                      LucideIcons.heartPulse,
                      isAr ? 'تسجيل العلامات الحيوية' : 'Record vitals',
                      AppColors.pulseTeal,
                    ),
                  ),
                if (isCheckedIn)
                  PopupMenuItem(
                    value: 'journey',
                    child: _menuRow(
                      LucideIcons.mapPin,
                      isAr ? 'تحديث موقع المريض' : 'Update location',
                      AppColors.aqua,
                    ),
                  ),
                if (canCollect)
                  PopupMenuItem(
                    value: 'collect-payment',
                    child: _menuRow(
                      LucideIcons.banknote,
                      isAr ? 'تحصيل الدفع' : 'Collect payment',
                      AppColors.emerald,
                    ),
                  ),
                if (canConfirm)
                  PopupMenuItem(
                    value: 'confirm',
                    child: _menuRow(
                      LucideIcons.badgeCheck,
                      isAr ? 'تأكيد الموعد' : 'Confirm appointment',
                      AppColors.emerald,
                    ),
                  ),
                if (canNoShow)
                  PopupMenuItem(
                    value: 'no-show',
                    child: _menuRow(
                      LucideIcons.userX,
                      isAr ? 'تسجيل عدم الحضور' : 'Mark no-show',
                      AppColors.amber,
                    ),
                  ),
                if (canCancel)
                  PopupMenuItem(
                    value: 'cancel',
                    child: _menuRow(
                      LucideIcons.trash2,
                      isAr ? 'إلغاء الموعد' : 'Cancel appointment',
                      AppColors.error,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _menuRow(IconData icon, String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 9),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }

  Widget _queuePanel(bool isAr, LiveQueueState queue, Color muted, Color text) {
    final active = queue.entries.where((entry) => entry.isActive).toList();
    return PulseLiquidGlass(
      level: GlassLevel.medium,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                LucideIcons.listOrdered,
                size: 18,
                color: AppColors.electricCyan,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isAr
                      ? 'الطابور المباشر (${active.length})'
                      : 'Live queue (${active.length})',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: text,
                  ),
                ),
              ),
              IconButton(
                tooltip: isAr ? 'تحديث الطابور' : 'Refresh queue',
                onPressed: queue.isLoading
                    ? null
                    : () => ref.read(liveQueueProvider.notifier).refresh(),
                icon: queue.isLoading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(LucideIcons.refreshCw, size: 17),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (active.isEmpty)
            Text(
              isAr
                  ? 'لا يوجد مرضى في الطابور الآن.'
                  : 'No patients in the queue right now.',
              style: TextStyle(fontSize: 12, color: muted),
            )
          else
            ...active
                .take(8)
                .map(
                  (entry) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: _queueStatusColor(
                              entry.status,
                            ).withAlpha(22),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            entry.ticketNumber,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: _queueStatusColor(entry.status),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                entry.patientName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: text,
                                ),
                              ),
                              Text(
                                '${entry.departmentName} • ${entry.waitedMinutes} ${isAr ? 'د' : 'min'}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 9.5, color: muted),
                              ),
                            ],
                          ),
                        ),
                        PulseBadge(
                          label: _queueStatusLabel(entry.status, isAr),
                          variant: _queueStatusVariant(entry.status),
                          fontSize: 8.5,
                        ),
                      ],
                    ),
                  ),
                ),
          if (queue.entries.isNotEmpty) ...[
            const SizedBox(height: 4),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton.icon(
                onPressed: () => context.push('/queue-board'),
                icon: const Icon(LucideIcons.arrowLeft, size: 15),
                label: Text(isAr ? 'لوحة الطوابير' : 'Queue board'),
              ),
            ),
          ],
        ],
      ),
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

  Widget _errorBanner(String message, bool isAr, VoidCallback onRetry) {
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

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _statusLabel(String status, bool isAr) {
    switch (status) {
      case 'BOOKED':
        return isAr ? 'محجوز' : 'Booked';
      case 'CONFIRMED':
        return isAr ? 'مؤكد' : 'Confirmed';
      case 'ARRIVED':
        return isAr ? 'وصل' : 'Arrived';
      case 'WAITING':
        return isAr ? 'في الانتظار' : 'Waiting';
      case 'IN_CONSULTATION':
        return isAr ? 'داخل الكشف' : 'In consultation';
      case 'COMPLETED':
        return isAr ? 'مكتمل' : 'Completed';
      case 'CANCELLED':
        return isAr ? 'ملغي' : 'Cancelled';
      case 'NO_SHOW':
        return isAr ? 'لم يحضر' : 'No show';
      default:
        return status;
    }
  }

  PulseBadgeVariant _statusVariant(String status) {
    switch (status) {
      case 'BOOKED':
        return PulseBadgeVariant.info;
      case 'CONFIRMED':
        return PulseBadgeVariant.cyan;
      case 'ARRIVED':
      case 'WAITING':
        return PulseBadgeVariant.warning;
      case 'IN_CONSULTATION':
        return PulseBadgeVariant.info;
      case 'COMPLETED':
        return PulseBadgeVariant.success;
      case 'CANCELLED':
      case 'NO_SHOW':
        return PulseBadgeVariant.danger;
      default:
        return PulseBadgeVariant.neutral;
    }
  }

  String _queueStatusLabel(String status, bool isAr) {
    switch (status) {
      case 'WAITING':
        return isAr ? 'انتظار' : 'Waiting';
      case 'CALLED':
        return isAr ? 'نداء' : 'Called';
      case 'IN_SERVICE':
        return isAr ? 'خدمة' : 'Service';
      default:
        return status;
    }
  }

  PulseBadgeVariant _queueStatusVariant(String status) {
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

  Color _queueStatusColor(String status) {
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

  String _errorMessage(Object error, String fallback) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is String && data.isNotEmpty) {
        try {
          final decoded = jsonDecode(data);
          if (decoded is Map) {
            final nested = decoded['error'];
            if (nested is Map && nested['message'] != null) {
              return nested['message'].toString();
            }
            if (decoded['detail'] != null) {
              return decoded['detail'].toString();
            }
          }
        } catch (_) {
          // Fall through to the readable fallback.
        }
      }
      if (data is Map) {
        final nested = data['error'];
        if (nested is Map && nested['message'] != null) {
          return nested['message'].toString();
        }
        if (data['detail'] != null) return data['detail'].toString();
      }
      if (error.response?.statusCode == 403) {
        return ref.read(isArabicProvider)
            ? 'ليس لديك صلاحية لتنفيذ هذا الإجراء.'
            : 'You do not have permission to perform this action.';
      }
    }
    return fallback;
  }
}
