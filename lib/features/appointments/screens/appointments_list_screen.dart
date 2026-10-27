import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/widgets/pulse_button.dart';
import '../../auth/providers/auth_provider.dart';
import '../../engagement/providers/engagement_providers.dart';
import '../../engagement/widgets/cancel_refund_choice_sheet.dart';
import '../models/appointment_model.dart';
import '../providers/appointments_provider.dart';
import '../screens/checkin_pass_screen.dart';
import '../widgets/reschedule_appointment_sheet.dart';
import '../../doctor/screens/doctor_appointments_screen.dart';

class AppointmentsListScreen extends ConsumerStatefulWidget {
  const AppointmentsListScreen({super.key});

  @override
  ConsumerState<AppointmentsListScreen> createState() =>
      _AppointmentsListScreenState();
}

class _AppointmentsListScreenState extends ConsumerState<AppointmentsListScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _selectedTabIndex = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (_tabController.index != _selectedTabIndex) {
        setState(() {
          _selectedTabIndex = _tabController.index;
        });
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(appointmentsProvider.notifier).fetchAppointmentsFromBackend();
      ref.read(appointmentsProvider.notifier).loadPaymentConfig();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final appointmentsState = ref.watch(appointmentsProvider);
    final auth = ref.watch(authProvider);
    final role = (auth.user?.role ?? 'patient').toLowerCase();
    final isDoctor = role == 'doctor';
    if (isDoctor) {
      return const DoctorAppointmentsScreen();
    }
    final isReceptionist = role == 'receptionist' || role == 'reception';
    final isAdmin = role == 'admin' || role == 'hospital_admin';
    final isManager = role == 'manager' || role == 'department_manager';
    final isPatient = role == 'patient';
    final canBook = isPatient || isReceptionist || isAdmin;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final upcoming = appointmentsState.appointments
        .where((a) => a.isUpcoming)
        .toList();
    final past = appointmentsState.appointments
        .where((a) => !a.isUpcoming)
        .toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: MediaQuery.of(context).size.width < 600 ? 16 : 24,
              vertical: 16,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Top Header with 3D hospital artwork
                _buildHeader(
                  context,
                  isAr: isAr,
                  isDoctor: isDoctor,
                  isPatient: isPatient,
                  isManager: isManager,
                  canBook: canBook,
                  isDark: isDark,
                ),
                const SizedBox(height: 16),

                // 2. Segmented Pill Tab Bar (Upcoming vs Past)
                _buildSegmentedTabBar(
                  context,
                  isAr: isAr,
                  upcomingCount: upcoming.length,
                  pastCount: past.length,
                  isDark: isDark,
                ),
                const SizedBox(height: 16),

                // 3. Tab Views
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _AppointmentsListView(
                        appointments: upcoming,
                        isAr: isAr,
                        isUpcoming: true,
                        role: role,
                      ),
                      _AppointmentsListView(
                        appointments: past,
                        isAr: isAr,
                        isUpcoming: false,
                        role: role,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 4. Floating "Book new appointment >" pill for patients
          if (canBook)
            Positioned(
              left: 0,
              right: 0,
              bottom: 96,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 300),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _buildBookAppointmentButton(context, isAr: isAr),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context, {
    required bool isAr,
    required bool isDoctor,
    required bool isPatient,
    required bool isManager,
    required bool canBook,
    required bool isDark,
  }) {
    final title = isDoctor
        ? (isAr ? 'جدول العيادات والاستشارات' : 'Clinical Consultation Schedule')
        : isPatient
            ? (isAr ? 'مواعيدي' : 'My appointments')
            : isManager
                ? (isAr ? 'مواعيد القسم' : 'Department appointments')
                : (isAr ? 'إدارة مواعيد المستشفى' : 'Hospital appointment desk');

    final subtitle = isDoctor
        ? (isAr
            ? 'سجل المراجعين والمواعيد المحجوزة في عيادتك'
            : 'Registered patient visits booked for your clinics')
        : isPatient
            ? (isAr
                ? 'إدارة حجوزاتك وزياراتك الطبية'
                : 'Manage your healthcare visits')
        : (isAr
            ? 'تأكيد الحضور وتسجيل الوصول ومتابعة حالة كل موعد'
            : 'Confirm, check in, and track every hospital appointment');

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: MediaQuery.of(context).size.width < 600 ? 22 : 26,
                  fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white : const Color(0xFF0B2848),
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: MediaQuery.of(context).size.width < 600 ? 12.5 : 13.5,
                  color: isDark ? Colors.white60 : const Color(0xFF5A7B9A),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        if (isPatient) ...[
          const SizedBox(width: 8),
          Image.asset(
            isDark
                ? 'assets/images/hospital_illustration_dark.png'
                : 'assets/images/hospital_illustration_transparent.png',
            height: 56,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) =>
                const SizedBox.shrink(),
          ),
        ] else ...[
          if (!isPatient) ...[
            const SizedBox(width: 8),
            PulseButton(
              text: MediaQuery.of(context).size.width < 500
                  ? (isAr ? 'كشفي -50%' : 'My Visit -50%')
                  : (isAr
                      ? 'حجز كشف شخصي (خصم 50%)'
                      : 'Book my visit (50% off)'),
              icon: LucideIcons.badgePercent,
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              onPressed: () => context.push('/book?self=1'),
            ),
          ],
        ],
      ],
    );
  }

  Widget _buildSegmentedTabBar(
    BuildContext context, {
    required bool isAr,
    required int upcomingCount,
    required int pastCount,
    required bool isDark,
  }) {
    return Container(
      height: 46,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0D0D0D) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark ? Colors.white12 : const Color(0xFFE6F2FB),
        ),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF17C3B8), Color(0xFF0E9AA6)],
          ),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: AppColors.aqua.withOpacity(0.30),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        labelColor: Colors.white,
        unselectedLabelColor:
            isDark ? Colors.white60 : const Color(0xFF5A7B9A),
        labelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        tabs: [
          Tab(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(LucideIcons.calendar, size: 15),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    isAr
                        ? 'المواعيد القادمة ($upcomingCount)'
                        : 'Upcoming ($upcomingCount)',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          Tab(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(LucideIcons.history, size: 15),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    isAr
                        ? 'السجل السابق ($pastCount)'
                        : 'Past ($pastCount)',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBookAppointmentButton(BuildContext context, {required bool isAr}) {
    return Container(
      height: 52,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF17C3B8), Color(0xFF0E9AA6)],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF14B8B0).withOpacity(0.32),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => context.push('/book'),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                const Icon(
                  LucideIcons.calendarPlus,
                  color: Colors.white,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    AppStrings.bookAppointment(isAr),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Icon(
                  isAr ? LucideIcons.chevronLeft : LucideIcons.chevronRight,
                  color: Colors.white,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AppointmentsListView extends ConsumerStatefulWidget {
  final List<AppointmentModel> appointments;
  final bool isAr;
  final bool isUpcoming;
  final String role;

  const _AppointmentsListView({
    required this.appointments,
    required this.isAr,
    required this.isUpcoming,
    required this.role,
  });

  @override
  ConsumerState<_AppointmentsListView> createState() =>
      _AppointmentsListViewState();
}

class _AppointmentsListViewState extends ConsumerState<_AppointmentsListView>
    with WidgetsBindingObserver {
  final Set<String> _selectedIds = {};
  bool _isSelectMode = false;
  String? _pendingPaymentId;
  bool _checkingPayment = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _pendingPaymentId != null &&
        !_checkingPayment) {
      _checkPendingPayment(silent: true);
    }
  }

  Future<void> _checkPendingPayment({bool silent = false}) async {
    final appointmentId = _pendingPaymentId;
    if (appointmentId == null || _checkingPayment) return;
    setState(() => _checkingPayment = true);
    try {
      final payment = await ref
          .read(appointmentsProvider.notifier)
          .appointmentPaymentStatus(appointmentId);
      if (!mounted) return;
      final paid = payment['status']?.toString().toUpperCase() == 'PAID';
      if (paid) {
        _pendingPaymentId = null;
        _showSnack(
          widget.isAr ? 'تم تأكيد الدفع بنجاح.' : 'Payment confirmed successfully.',
        );
      } else if (!silent) {
        _showSnack(
          widget.isAr
              ? 'لم يصل تأكيد الدفع بعد.'
              : 'Payment is not confirmed yet.',
        );
      }
    } catch (error) {
      if (!silent && mounted) _showSnack(error.toString(), error: true);
    } finally {
      if (mounted) setState(() => _checkingPayment = false);
    }
  }

  Future<void> _payOnline(AppointmentModel appointment) async {
    if (appointment.id.isEmpty || _checkingPayment) return;
    final isAr = widget.isAr;
    setState(() => _checkingPayment = true);
    _pendingPaymentId = appointment.id;
    try {
      if (appointment.isPaid) {
        _pendingPaymentId = null;
        _showSnack(
          isAr ? 'تم دفع هذا الموعد بالفعل.' : 'This appointment is already paid.',
        );
        return;
      }

      // Navigate straight to the unified pixel-perfect payment & wallet screen
      context.push('/payment', extra: appointment);
      return;
    } catch (error) {
      if (mounted) _showSnack(error.toString(), error: true);
    } finally {
      if (mounted) setState(() => _checkingPayment = false);
    }
  }

  Future<void> _collectPayment(AppointmentModel appointment) async {
    final isAr = widget.isAr;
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
                  ? 'المبلغ المستحق: ${appointment.paymentAmount?.toStringAsFixed(2) ?? appointment.fee.toStringAsFixed(2)} جنيه'
                  : 'Amount due: ${appointment.paymentAmount?.toStringAsFixed(2) ?? appointment.fee.toStringAsFixed(2)} EGP',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              isAr
                  ? 'اختر طريقة الدفع في الاستقبال. سيتم إشعار المريض فور التحصيل.'
                  : 'Choose how the desk collected the fee. The patient is notified immediately.',
              style: const TextStyle(fontSize: 11.5, height: 1.5),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isAr ? 'تراجع' : 'Cancel'),
          ),
          OutlinedButton.icon(
            onPressed: () => Navigator.pop(ctx, 'CARD'),
            icon: const Icon(LucideIcons.creditCard, size: 15),
            label: Text(isAr ? 'بطاقة' : 'Card'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(ctx, 'CASH'),
            icon: const Icon(LucideIcons.banknote, size: 15),
            label: Text(isAr ? 'نقداً' : 'Cash'),
          ),
        ],
      ),
    );
    if (method == null) return;
    try {
      await ref
          .read(appointmentsProvider.notifier)
          .collectAppointmentPayment(appointment.id, method: method);
      _showSnack(
        isAr
            ? 'تم تسجيل الدفع وإشعار المريض.'
            : 'Payment collected and the patient was notified.',
      );
    } catch (error) {
      _showSnack(error.toString(), error: true);
    }
  }

  void _toggleSelectAll() {
    setState(() {
      if (_selectedIds.length == widget.appointments.length) {
        _selectedIds.clear();
      } else {
        _selectedIds.addAll(widget.appointments.map((a) => a.id));
      }
    });
  }

  Future<void> _cancelSelected() async {
    if (_selectedIds.isEmpty) return;
    final isAr = widget.isAr;
    final count = _selectedIds.length;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          isAr ? 'إلغاء المواعيد المحددة' : 'Cancel Selected Appointments',
        ),
        content: Text(
          isAr
              ? 'هل أنت متأكد من رغبتك في إلغاء $count موعد محدد؟'
              : 'Are you sure you want to cancel $count selected appointments?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(isAr ? 'تراجع' : 'Keep'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              isAr ? 'تأكيد الإلغاء' : 'Confirm Cancel',
              style: const TextStyle(color: AppColors.rose),
            ),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        final idsToCancel = _selectedIds.toList();
        final cancelled = await ref
            .read(appointmentsProvider.notifier)
            .cancelAppointmentsBatch(idsToCancel);
        setState(() {
          _selectedIds.clear();
          _isSelectMode = false;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                isAr
                    ? 'تم إلغاء $cancelled موعد بنجاح'
                    : 'Cancelled $cancelled appointments successfully.',
              ),
              backgroundColor: AppColors.success,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(error.toString()),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    }
  }

  Future<void> _cancelAll() async {
    final isAr = widget.isAr;
    final count = widget.appointments.length;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isAr ? 'إلغاء جميع المواعيد' : 'Cancel All Appointments'),
        content: Text(
          isAr
              ? 'هل أنت متأكد من رغبتك في إلغاء كافة مواعيدك القادمة ($count موعد) دفعة واحدة؟'
              : 'Are you sure you want to cancel all $count upcoming appointments at once?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(isAr ? 'تراجع' : 'Keep'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              isAr ? 'نعم، إلغاء الكل' : 'Yes, Cancel All',
              style: const TextStyle(color: AppColors.rose),
            ),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        final cancelled = await ref
            .read(appointmentsProvider.notifier)
            .cancelAllUpcomingAppointments();
        setState(() {
          _selectedIds.clear();
          _isSelectMode = false;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                isAr
                    ? 'تم إلغاء $cancelled موعد قادم بنجاح'
                    : 'Cancelled $cancelled upcoming appointments.',
              ),
              backgroundColor: AppColors.success,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(error.toString()),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    }
  }

  bool get _isPatient => widget.role == 'patient';
  bool get _isDoctor => widget.role == 'doctor';
  bool get _canManage =>
      widget.role == 'receptionist' ||
      widget.role == 'reception' ||
      widget.role == 'admin' ||
      widget.role == 'hospital_admin';
  bool get _canCheckIn => _canManage || widget.role == 'nurse';

  Future<bool> _confirm({
    required String title,
    required String message,
    required String confirmLabel,
  }) async {
    final isAr = widget.isAr;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(isAr ? 'تراجع' : 'Keep'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              confirmLabel,
              style: const TextStyle(color: AppColors.rose),
            ),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  void _showSnack(String message, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? AppColors.error : AppColors.success,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _payWithWallet(AppointmentModel appointment) async {
    if (appointment.id.isEmpty || _checkingPayment) return;
    final isAr = widget.isAr;
    setState(() => _checkingPayment = true);
    try {
      await ref
          .read(appointmentsProvider.notifier)
          .payAppointmentWithWallet(appointment.id);
      ref.invalidate(walletProvider);
      if (!mounted) return;
      _showSnack(
        isAr
            ? 'تم سداد رسوم الموعد لحظياً من محفظة التطبيق!'
            : 'Appointment paid instantly from your In-App Wallet!',
      );
    } catch (error) {
      if (mounted) _showSnack(error.toString(), error: true);
    } finally {
      if (mounted) setState(() => _checkingPayment = false);
    }
  }

  Future<void> _cancelAppointment(AppointmentModel appointment) async {
    final isAr = widget.isAr;
    final paidAmount = appointment.isPaid
        ? (appointment.paymentAmount ?? appointment.fee)
        : 0.0;
    final decision = await showCancelRefundChoiceSheet(
      context,
      isAr: isAr,
      doctorName: appointment.getLocalizedDoctorName(isAr),
      paidAmount: paidAmount,
      isPaid: appointment.isPaid,
      departmentName: appointment.getLocalizedDepartment(isAr),
    );
    if (decision == null || !decision.confirmed || !mounted) return;
    try {
      final refundInfo = await ref
          .read(appointmentsProvider.notifier)
          .cancelAppointment(
            appointment.id,
            reason: _isPatient ? 'Patient cancellation' : 'Staff cancellation',
            refundTo: decision.refundTo,
          );
      ref.invalidate(walletProvider);
      if (!mounted) return;
      final refundedAmt = (refundInfo['refunded'] as num?)?.toDouble() ?? 0.0;
      final dest = refundInfo['refund_to']?.toString().toUpperCase() ??
          decision.refundTo;
      if (refundedAmt > 0) {
        if (dest == 'BANK') {
          _showSnack(
            isAr
                ? 'تم إلغاء الموعد وإرسال طلب استرداد ${refundedAmt.toStringAsFixed(0)} ج.م إلى الحساب البنكي عبر Paymob (يستغرق 3–14 يوم عمل حسب البنك).'
                : 'Cancelled & ${refundedAmt.toStringAsFixed(0)} EGP refund submitted to your Bank Account via Paymob (takes 3–14 business days).',
          );
        } else {
          _showSnack(
            isAr
                ? 'تم إلغاء الموعد وإضافة ${refundedAmt.toStringAsFixed(0)} ج.م لحظياً إلى محفظة التطبيق!'
                : 'Cancelled & ${refundedAmt.toStringAsFixed(0)} EGP refunded instantly to your In-App Wallet!',
          );
        }
      } else {
        _showSnack(isAr ? 'تم إلغاء الموعد بنجاح.' : 'Appointment cancelled.');
      }
    } catch (error) {
      _showSnack(error.toString(), error: true);
    }
  }

  Future<void> _updateStatus(
    AppointmentModel appointment,
    String action,
  ) async {
    final isAr = widget.isAr;
    final labels = {
      'confirm': isAr ? 'تأكيد الموعد' : 'Confirm appointment',
      'check_in': isAr ? 'تسجيل وصول المريض' : 'Check in patient',
      'no_show': isAr ? 'تسجيل عدم الحضور' : 'Mark no-show',
      'start': isAr ? 'بدء الكشف' : 'Start consultation',
      'complete': isAr ? 'إنهاء الكشف' : 'Complete consultation',
    };
    final label = labels[action] ?? action;
    if (action == 'no_show') {
      final confirmed = await _confirm(
        title: label,
        message: isAr
            ? 'سيتم تسجيل المريض كعدم حضور وإلغاء الدور. هل تريد المتابعة؟'
            : 'The patient will be marked as a no-show and the queue entry released. Continue?',
        confirmLabel: isAr ? 'تسجيل عدم الحضور' : 'Mark no-show',
      );
      if (!confirmed) return;
    }
    try {
      await ref
          .read(appointmentsProvider.notifier)
          .updateAppointmentStatus(appointment.id, action);
      _showSnack(
        isAr ? 'تم تنفيذ: $label' : 'Done: $label',
      );
    } catch (error) {
      _showSnack(error.toString(), error: true);
    }
  }

  List<Widget> _staffActionButtons(AppointmentModel appointment, bool isAr) {
    final status = appointment.status.toLowerCase();
    final isToday = DateUtils.isSameDay(appointment.dateTime, DateTime.now());
    final buttons = <Widget>[];

    if (_isDoctor) {
      if (const {'arrived', 'waiting', 'called'}.contains(status)) {
        buttons.add(
          OutlinedButton.icon(
            onPressed: () => _updateStatus(appointment, 'start'),
            icon: const Icon(LucideIcons.play, size: 14),
            label: Text(
              isAr ? 'بدء الكشف' : 'Start visit',
              style: const TextStyle(fontSize: 11.5),
            ),
          ),
        );
      }
      if (status == 'in_consultation' || status == 'in_progress') {
        buttons.add(
          FilledButton.icon(
            onPressed: () => _updateStatus(appointment, 'complete'),
            icon: const Icon(LucideIcons.checkCheck, size: 14),
            label: Text(
              isAr ? 'إنهاء الكشف' : 'Complete visit',
              style: const TextStyle(fontSize: 11.5),
            ),
          ),
        );
      }
    } else {
      if (_canManage && status == 'booked') {
        buttons.add(
          OutlinedButton.icon(
            onPressed: () => _updateStatus(appointment, 'confirm'),
            icon: const Icon(LucideIcons.badgeCheck, size: 14),
            label: Text(
              isAr ? 'تأكيد' : 'Confirm',
              style: const TextStyle(fontSize: 11.5),
            ),
          ),
        );
      }
      if (_canCheckIn &&
          isToday &&
          const {'booked', 'confirmed'}.contains(status)) {
        buttons.add(
          FilledButton.tonalIcon(
            onPressed: () => _updateStatus(appointment, 'check_in'),
            icon: const Icon(LucideIcons.logIn, size: 14),
            label: Text(
              isAr ? 'تسجيل وصول' : 'Check in',
              style: const TextStyle(fontSize: 11.5),
            ),
          ),
        );
      }
      if (_canManage &&
          isToday &&
          const {'booked', 'confirmed'}.contains(status)) {
        buttons.add(
          TextButton.icon(
            onPressed: () => _updateStatus(appointment, 'no_show'),
            icon: const Icon(LucideIcons.userX, size: 14),
            label: Text(
              isAr ? 'لم يحضر' : 'No-show',
              style: const TextStyle(fontSize: 11.5),
            ),
          ),
        );
      }
    }
    return buttons;
  }

  String _formatAppointmentDateTime(DateTime dt, bool isAr) {
    final now = DateTime.now();
    final isToday = DateUtils.isSameDay(dt, now);
    final isTomorrow =
        DateUtils.isSameDay(dt, now.add(const Duration(days: 1)));
    final timeStr = DateFormat('h:mm a', isAr ? 'ar' : 'en').format(dt);

    if (isToday) {
      return isAr ? 'اليوم، $timeStr' : 'Today, $timeStr';
    } else if (isTomorrow) {
      return isAr ? 'غداً، $timeStr' : 'Tomorrow, $timeStr';
    } else {
      final dateStr = DateFormat('EEE d MMM', isAr ? 'ar' : 'en').format(dt);
      return '$dateStr • $timeStr';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.isAr;
    final isUpcoming = widget.isUpcoming;
    final appointments = widget.appointments;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (appointments.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF141414) : const Color(0xFFF1F5F9),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                LucideIcons.calendarX,
                size: 40,
                color: Color(0xFF5A7B9A),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              isAr
                  ? 'لا توجد مواعيد في هذا القسم'
                  : 'No appointments in this section',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white70 : const Color(0xFF5A7B9A),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        // Section Header Row: Title on left ("Upcoming"), "Select to cancel" on right
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isUpcoming
                    ? (isAr ? 'المواعيد القادمة' : 'Upcoming')
                    : (isAr ? 'الزيارات السابقة' : 'Past visits'),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white : const Color(0xFF0B2848),
                ),
              ),
              if (isUpcoming && _isPatient)
                InkWell(
                  onTap: () {
                    setState(() {
                      _isSelectMode = !_isSelectMode;
                      if (!_isSelectMode) _selectedIds.clear();
                    });
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _isSelectMode
                              ? LucideIcons.checkSquare
                              : LucideIcons.trash2,
                          size: 14,
                          color: const Color(0xFFEF4444),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          _isSelectMode
                              ? (isAr ? 'إلغاء التحديد' : 'Done')
                              : (isAr ? 'تحديد للإلغاء' : 'Select to cancel'),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFEF4444),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),

        // Multi-select bulk cancellation bar
        if (_isSelectMode && isUpcoming && _isPatient)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1F1212) : const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: const Color(0xFFEF4444).withOpacity(0.3),
              ),
            ),
            child: Row(
              children: [
                TextButton(
                  onPressed: _toggleSelectAll,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    minimumSize: Size.zero,
                  ),
                  child: Text(
                    _selectedIds.length == appointments.length
                        ? (isAr ? 'إلغاء تحديد الكل' : 'Deselect All')
                        : (isAr
                            ? 'تحديد الكل (${appointments.length})'
                            : 'Select All (${appointments.length})'),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFEF4444),
                    ),
                  ),
                ),
                const Spacer(),
                if (_selectedIds.isNotEmpty)
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFEF4444),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      minimumSize: Size.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: _cancelSelected,
                    icon: const Icon(LucideIcons.trash2, size: 14),
                    label: Text(
                      isAr
                          ? 'إلغاء (${_selectedIds.length})'
                          : 'Cancel (${_selectedIds.length})',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                if (_selectedIds.isEmpty)
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFEF4444),
                      side: const BorderSide(
                        color: Color(0xFFEF4444),
                        width: 1,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      minimumSize: Size.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: _cancelAll,
                    icon: const Icon(LucideIcons.trash, size: 13),
                    label: Text(
                      isAr ? 'إلغاء الكل' : 'Cancel All',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
          ),

        // List of appointment cards matching patient_3 mockup
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.only(bottom: 120),
            itemCount: appointments.length,
            separatorBuilder: (context, index) => const SizedBox(height: 14),
            itemBuilder: (context, index) {
              final apt = appointments[index];
              final isSelected = _selectedIds.contains(apt.id);
              final formattedTime = _formatAppointmentDateTime(apt.dateTime, isAr);

              return _buildAppointmentCard(
                apt: apt,
                formattedTime: formattedTime,
                isSelected: isSelected,
                isDark: isDark,
                isAr: isAr,
                isUpcoming: isUpcoming,
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildAppointmentCard({
    required AppointmentModel apt,
    required String formattedTime,
    required bool isSelected,
    required bool isDark,
    required bool isAr,
    required bool isUpcoming,
  }) {
    final status = apt.status.toLowerCase();
    final terminal = status == 'cancelled' ||
        status == 'completed' ||
        status == 'no_show';
    final staffView = widget.role != 'patient';
    final patientName = (apt.patientName ?? '').trim();
    final showPatient = staffView && patientName.isNotEmpty;
    final auth = ref.watch(authProvider);
    final isMySelfBooking = (auth.user?.name.trim().isNotEmpty == true &&
        apt.patientName?.trim().toLowerCase() ==
            auth.user!.name.trim().toLowerCase());

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0D0D0D) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isSelected
              ? const Color(0xFF0FA3A3)
              : (isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
          width: isSelected ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.2 : 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: _isSelectMode
              ? () {
                  setState(() {
                    if (isSelected) {
                      _selectedIds.remove(apt.id);
                    } else {
                      _selectedIds.add(apt.id);
                    }
                  });
                }
              : null,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Row: Avatar + Details + Status Badge
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_isSelectMode) ...[
                      Checkbox(
                        value: isSelected,
                        activeColor: const Color(0xFF0FA3A3),
                        onChanged: (val) {
                          setState(() {
                            if (val == true) {
                              _selectedIds.add(apt.id);
                            } else {
                              _selectedIds.remove(apt.id);
                            }
                          });
                        },
                      ),
                      const SizedBox(width: 4),
                    ],

                    // Doctor avatar image matching mockup
                    ClipOval(
                      child: Image.asset(
                        apt.doctorAvatarAsset,
                        width: 50,
                        height: 50,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFE0F7FA), Color(0xFFB2EBF2)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: const Color(0xFF0FA3A3).withOpacity(0.3),
                              width: 1.5,
                            ),
                          ),
                          child: const Center(
                            child: Icon(
                              LucideIcons.stethoscope,
                              color: Color(0xFF0E9AA6),
                              size: 24,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Main info: Time, Department, Doctor
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Text(
                                  formattedTime,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF0E9AA6),
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 6),
                              _buildStatusBadge(apt, isAr: isAr),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            showPatient
                                ? patientName
                                : apt.getLocalizedDepartment(isAr),
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF0B2848),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            showPatient
                                ? '${apt.getLocalizedDepartment(isAr)} • '
                                      '${apt.getLocalizedDoctorName(isAr)}'
                                : apt.getLocalizedDoctorName(isAr),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                              color: isDark
                                  ? Colors.white60
                                  : const Color(0xFF5A7B9A),
                            ),
                          ),
                          if (showPatient &&
                              (apt.patientPhone ?? '').trim().isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              apt.patientPhone!.trim(),
                              textDirection: ui.TextDirection.ltr,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF7C93B4),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Clinic Location Line with Pin Icon
                Row(
                  children: [
                    const Icon(
                      LucideIcons.mapPin,
                      size: 15,
                      color: Color(0xFF0FA3A3),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        (apt.clinicRoom.trim().isNotEmpty &&
                                apt.clinicRoom.trim() != '-')
                            ? apt.getLocalizedClinicRoom(isAr)
                            : [
                                if ((apt.hospitalName ?? '').trim().isNotEmpty)
                                  apt.hospitalName!.trim(),
                                apt.getLocalizedDepartment(isAr),
                              ]
                                .where(
                                  (e) => e.trim().isNotEmpty && e.trim() != '-',
                                )
                                .join(' • '),
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: isDark
                              ? Colors.white70
                              : const Color(0xFF475569),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (apt.ticketNumber != null) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.white10
                              : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '#${apt.ticketNumber}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0E9AA6),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),

                // Payment Status Hint if pending
                if (apt.needsPayment && !terminal) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: const Color(0xFFFDE68A),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          LucideIcons.alertCircle,
                          size: 14,
                          color: Color(0xFFD97706),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            isAr
                                ? 'رسوم الكشف: ${apt.paymentAmount?.toStringAsFixed(0) ?? apt.fee.toStringAsFixed(0)} ج.م (بانتظار السداد)'
                                : 'Visit fee: ${apt.paymentAmount?.toStringAsFixed(0) ?? apt.fee.toStringAsFixed(0)} EGP (Pending payment)',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFFB45309),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // Action Buttons matching patient_3 mockup
                if (isUpcoming && !terminal) ...[
                  const SizedBox(height: 14),
                  if (_isPatient || isMySelfBooking) ...[
                    Row(
                      children: [
                        // Button 1: [ 🔲 View QR ]
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(
                                color: Color(0xFF0FA3A3),
                                width: 1.5,
                              ),
                              foregroundColor: const Color(0xFF0FA3A3),
                              backgroundColor: Colors.transparent,
                              minimumSize: const Size.fromHeight(42),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: () => showCheckInPassSheet(
                              context,
                              appointment: apt,
                            ),
                            icon: const Icon(LucideIcons.qrCode, size: 16),
                            label: Text(
                              isAr ? 'تذكرة الحضور' : 'View QR',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),

                        // Button 2: [ View details > ]
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0FA3A3),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              minimumSize: const Size.fromHeight(42),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: () {
                              context.go('/journey');
                            },
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  isAr ? 'التفاصيل' : 'View details',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  isAr
                                      ? LucideIcons.chevronLeft
                                      : LucideIcons.chevronRight,
                                  size: 15,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),

                    // Extra Payment / Cancel Actions if required
                    if (apt.canPayOnline || !terminal) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          if (apt.canPayOnline) ...[
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFF0E9AA6),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                minimumSize: Size.zero,
                              ),
                              onPressed: _checkingPayment
                                  ? null
                                  : () => _payOnline(apt),
                              icon: const Icon(LucideIcons.creditCard, size: 13),
                              label: Text(
                                isAr ? 'دفع عبر Paymob' : 'Paymob Egypt',
                                style: const TextStyle(fontSize: 11),
                              ),
                            ),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFF0E9AA6),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                minimumSize: Size.zero,
                              ),
                              onPressed: _checkingPayment
                                  ? null
                                  : () => _payWithWallet(apt),
                              icon: const Icon(LucideIcons.wallet, size: 13),
                              label: Text(
                                isAr ? 'دفع بالمحفظة' : 'Pay with Wallet',
                                style: const TextStyle(fontSize: 11),
                              ),
                            ),
                          ],
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF0E9AA6),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              minimumSize: Size.zero,
                            ),
                            onPressed: () => showRescheduleAppointmentSheet(
                              context,
                              appointment: apt,
                            ),
                            icon: const Icon(LucideIcons.calendarClock, size: 13),
                            label: Text(
                              isAr ? 'تعديل الموعد' : 'Reschedule',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              foregroundColor: const Color(0xFFEF4444),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              minimumSize: Size.zero,
                            ),
                            onPressed: () => _cancelAppointment(apt),
                            icon: const Icon(LucideIcons.trash2, size: 13),
                            label: Text(
                              isAr ? 'إلغاء واسترداد' : 'Cancel & Refund',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ] else ...[
                    // Doctor & Staff Action Buttons
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        ..._staffActionButtons(apt, isAr),
                        if (_canManage && apt.needsPayment)
                          OutlinedButton.icon(
                            onPressed: () => _collectPayment(apt),
                            icon: const Icon(LucideIcons.banknote, size: 14),
                            label: Text(
                              isAr ? 'تحصيل الدفع' : 'Collect payment',
                              style: const TextStyle(fontSize: 11.5),
                            ),
                          ),
                        TextButton.icon(
                          onPressed: () => context.go(
                            _isPatient ? '/dashboard' : '/queue-board',
                          ),
                          icon: const Icon(LucideIcons.activity, size: 14),
                          label: Text(
                            isAr ? 'لوحة الطابور' : 'Queue board',
                            style: const TextStyle(fontSize: 11.5),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(AppointmentModel apt, {required bool isAr}) {
    final status = apt.status.toLowerCase();
    Color bg;
    Color fg;
    String label;
    IconData? icon;

    switch (status) {
      case 'confirmed':
        bg = const Color(0xFFDCFCE7);
        fg = const Color(0xFF15803D);
        label = isAr ? 'مؤكد' : 'Confirmed';
        icon = LucideIcons.check;
        break;
      case 'booked':
        bg = const Color(0xFFE0F2FE);
        fg = const Color(0xFF0369A1);
        label = isAr ? 'محجوز' : 'Scheduled';
        icon = LucideIcons.clock;
        break;
      case 'waiting':
      case 'arrived':
        bg = const Color(0xFFFEF3C7);
        fg = const Color(0xFFB45309);
        label = isAr ? 'بالانتظار' : 'Waiting';
        icon = LucideIcons.hourglass;
        break;
      case 'completed':
        bg = const Color(0xFFE0F7FA);
        fg = const Color(0xFF00838F);
        label = isAr ? 'مكتمل' : 'Completed';
        icon = LucideIcons.checkCheck;
        break;
      case 'cancelled':
      case 'no_show':
        bg = const Color(0xFFFEE2E2);
        fg = const Color(0xFFB91C1C);
        label = isAr ? 'ملغي' : 'Cancelled';
        icon = LucideIcons.x;
        break;
      default:
        bg = const Color(0xFFF1F5F9);
        fg = const Color(0xFF475569);
        label = apt.getLocalizedStatus(isAr);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11, color: fg),
            const SizedBox(width: 3),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}
