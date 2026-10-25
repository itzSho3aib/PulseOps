import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/pulse_badge.dart';
import '../../../core/widgets/pulse_button.dart';
import '../../../core/widgets/pulse_liquid_glass.dart';
import '../../auth/providers/auth_provider.dart';
import '../../engagement/widgets/paymob_demo_sheet.dart';
import '../../engagement/providers/engagement_providers.dart';
import '../models/appointment_model.dart';
import '../models/hospital_model.dart';
import '../providers/appointments_provider.dart';
import '../providers/doctors_directory_provider.dart';
import '../providers/patient_search_provider.dart';

class BookAppointmentScreen extends ConsumerStatefulWidget {
  final String? initialDepartment;
  final String? initialDoctorId;
  final String? initialHospitalId;
  final bool staffSelfBooking;

  const BookAppointmentScreen({
    super.key,
    this.initialDepartment,
    this.initialDoctorId,
    this.initialHospitalId,
    this.staffSelfBooking = false,
  });

  @override
  ConsumerState<BookAppointmentScreen> createState() =>
      _BookAppointmentScreenState();
}

class _BookAppointmentScreenState extends ConsumerState<BookAppointmentScreen>
    with WidgetsBindingObserver {
  String? _departmentId;
  String? _doctorId;
  DateTime _selectedDate = DateTime.now();
  List<AvailableSlot> _slots = const [];
  String? _selectedSlot;
  String? _slotError;
  String? _lastSlotKey;
  bool _slotsLoading = false;
  bool _booking = false;
  bool _syncScheduled = false;
  bool _checkingPayment = false;
  String _paymentMethod = 'WALLET';
  String? _pendingAppointmentId;
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _dateSlotSectionKey = GlobalKey();
  final TextEditingController _patientController = TextEditingController();
  final TextEditingController _unifiedSearchController =
      TextEditingController();
  Timer? _patientDebounce;
  String _patientQuery = '';
  String _unifiedQuery = '';
  bool _showAllDepartments = true;
  PatientSummary? _selectedPatient;
  late bool _selfBooking;

  @override
  void initState() {
    super.initState();
    _selfBooking = widget.staffSelfBooking;
    WidgetsBinding.instance.addObserver(this);
    final now = DateTime.now();
    if (now.hour >= 18) {
      _selectedDate = now.add(const Duration(days: 1));
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _applyInitialHospital();
      ref.read(appointmentsProvider.notifier).loadPaymentConfig();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _patientDebounce?.cancel();
    _scrollController.dispose();
    _patientController.dispose();
    _unifiedSearchController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _pendingAppointmentId != null &&
        !_checkingPayment) {
      _checkPendingPayment(silent: true);
    }
  }

  Future<void> _applyInitialHospital() async {
    if (!mounted) return;
    var state = ref.read(appointmentsProvider);
    final target = widget.initialHospitalId?.trim();
    if (target != null &&
        target.isNotEmpty &&
        target != state.selectedHospitalId) {
      await ref.read(appointmentsProvider.notifier).selectHospital(target);
      if (!mounted) return;
      state = ref.read(appointmentsProvider);
    }
    _syncSelection(state);
  }

  void _onPatientQueryChanged(String value) {
    _patientDebounce?.cancel();
    final term = value.trim();
    if (term.length < 2) {
      if (_patientQuery.isNotEmpty) {
        setState(() => _patientQuery = '');
      }
      return;
    }
    _patientDebounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      setState(() => _patientQuery = term);
    });
  }

  void _selectPatient(PatientSummary patient) {
    FocusScope.of(context).unfocus();
    setState(() {
      _selectedPatient = patient;
      _patientQuery = '';
      _patientController.clear();
    });
  }

  void _scheduleSync(AppointmentsState state) {
    if (_syncScheduled) return;
    _syncScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncScheduled = false;
      if (!mounted) return;
      _syncSelection(state);
    });
  }

  void _syncSelection(AppointmentsState state) {
    if (state.hospitals.isEmpty || state.isCatalogLoading) return;

    String? departmentId;
    for (final department in state.departments) {
      if (department.id == _departmentId) {
        departmentId = _departmentId;
        break;
      }
    }
    if (departmentId == null) {
      final initial = _findInitialDepartment(state.departments);
      if (initial != null) departmentId = initial.id;
    }
    if (departmentId == null) return;

    final departmentDoctors = state.doctors
        .where((doctor) => doctor.departmentId == departmentId)
        .toList();
    String? doctorId;
    for (final doctor in departmentDoctors) {
      if (doctor.id == _doctorId) {
        doctorId = _doctorId;
        break;
      }
    }
    if (doctorId == null && departmentDoctors.isNotEmpty) {
      DoctorModel? initial;
      if (widget.initialDoctorId != null &&
          widget.initialDoctorId!.isNotEmpty) {
        for (final doctor in departmentDoctors) {
          if (doctor.id == widget.initialDoctorId) {
            initial = doctor;
            break;
          }
        }
      }
      doctorId = (initial ?? departmentDoctors.first).id;
    }

    final changed = departmentId != _departmentId || doctorId != _doctorId;
    if (changed) {
      setState(() {
        _departmentId = departmentId;
        _doctorId = doctorId;
        _selectedSlot = null;
        _slots = const [];
        _slotError = null;
        _lastSlotKey = null;
      });
    }

    final key = '$doctorId|${_dateKey(_selectedDate)}';
    if (key != _lastSlotKey && doctorId != null && doctorId.isNotEmpty) {
      _lastSlotKey = key;
      _loadSlots();
    }
  }

  DepartmentModel? _findInitialDepartment(List<DepartmentModel> departments) {
    if (departments.isEmpty) return null;
    final raw = (widget.initialDepartment ?? '').trim().toLowerCase();
    if (raw.isEmpty) return departments.first;
    for (final department in departments) {
      if (department.id.toLowerCase() == raw ||
          department.code.toLowerCase() == raw ||
          department.nameEn.toLowerCase() == raw ||
          department.nameAr.toLowerCase() == raw ||
          department.nameEn.toLowerCase().contains(raw) ||
          raw.contains(department.nameEn.toLowerCase())) {
        return department;
      }
    }
    return departments.first;
  }

  Future<void> _loadSlots() async {
    final doctorId = _doctorId;
    if (doctorId == null || doctorId.isEmpty) return;
    final key = '$doctorId|${_dateKey(_selectedDate)}';
    setState(() {
      _slotsLoading = true;
      _slotError = null;
    });
    try {
      final slots = await ref
          .read(appointmentsProvider.notifier)
          .fetchAvailableSlots(doctorId, _selectedDate);
      if (!mounted || key != _lastSlotKey) return;
      setState(() {
        _slots = slots;
        _slotsLoading = false;
        if (_selectedSlot == null ||
            !slots.any(
              (slot) => slot.start == _selectedSlot && slot.available,
            )) {
          final firstAvailable = slots.where((slot) => slot.available).firstOrNull;
          _selectedSlot = firstAvailable?.start;
        }
      });
    } catch (error) {
      if (!mounted || key != _lastSlotKey) return;
      setState(() {
        _slotsLoading = false;
        _slots = const [];
        _slotError = error.toString();
      });
    }
  }

  void _selectDepartment(String departmentId, AppointmentsState state) {
    final doctors = state.doctors
        .where((doctor) => doctor.departmentId == departmentId)
        .toList();
    setState(() {
      _departmentId = departmentId;
      _doctorId = doctors.isEmpty ? null : doctors.first.id;
      _selectedSlot = null;
      _slots = const [];
      _slotError = null;
      _lastSlotKey = null;
    });
    if (_doctorId != null) {
      _lastSlotKey = '${_doctorId!}|${_dateKey(_selectedDate)}';
      _loadSlots();
    }
  }

  void _selectDate(DateTime date) {
    setState(() {
      _selectedDate = date;
      _selectedSlot = null;
      _slots = const [];
      _slotError = null;
      _lastSlotKey = null;
    });
    if (_doctorId != null && _doctorId!.isNotEmpty) {
      _lastSlotKey = '${_doctorId!}|${_dateKey(date)}';
      _loadSlots();
    }
  }

  Future<void> _changeHospital(String hospitalId) async {
    if (hospitalId.isEmpty) return;
    setState(() {
      _departmentId = null;
      _doctorId = null;
      _selectedSlot = null;
      _slots = const [];
      _slotError = null;
      _lastSlotKey = null;
    });
    await ref.read(appointmentsProvider.notifier).selectHospital(hospitalId);
  }

  void _handleContinueBooking(AppointmentsState state, bool isPatient) {
    final isAr = ref.read(isArabicProvider);
    final doctor = _selectedDoctor(state);
    if (state.selectedHospital == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isAr ? 'يرجى اختيار المستشفى أولاً.' : 'Please select a hospital first.'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    if (doctor == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isAr ? 'يرجى اختيار الطبيب أولاً.' : 'Please select a doctor first.'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    if (_selectedSlot == null) {
      final firstAvailable = _slots.where((s) => s.available).firstOrNull;
      if (firstAvailable != null) {
        setState(() => _selectedSlot = firstAvailable.start);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isAr
                  ? 'لا توجد فترات متاحة في هذا اليوم، يرجى اختيار تاريخ آخر من الأعلى.'
                  : 'No slots available on this date, please choose another date.',
            ),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
    }
    final staffSelfBooking = !isPatient && _selfBooking;
    if (!isPatient && !staffSelfBooking && _selectedPatient == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'يرجى اختيار المريض أولاً أو تفعيل "حجز كادر لنفسي" إذا كان الكشف لك شخصياً.'
                : 'Please select a patient first or toggle "Staff booking for myself".',
          ),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    _book(state, isPatient);
  }

  Future<void> _book(AppointmentsState state, bool isPatient) async {
    if (_booking) return;
    final department = _selectedDepartment(state);
    final doctor = _selectedDoctor(state);
    final staffSelfBooking = !isPatient && _selfBooking;
    if (!isPatient && !staffSelfBooking && _selectedPatient == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ابحث عن المريض واختر ملفه قبل تأكيد الحجز.'),
        ),
      );
      return;
    }
    if (department == null || doctor == null || _selectedSlot == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('يرجى اختيار القسم والطبيب والوقت المتاح أولاً.'),
        ),
      );
      return;
    }

    final rawFee = doctor.fee;
    final payableFee = staffSelfBooking ? (rawFee / 2) : rawFee;
    final wantsWallet = (isPatient || staffSelfBooking) && _paymentMethod == 'WALLET';
    final wantsCard = (isPatient || staffSelfBooking) && _paymentMethod == 'ONLINE';
    final wantsEWallet = (isPatient || staffSelfBooking) && _paymentMethod == 'EWALLET';

    if (wantsWallet) {
      final currentBal = ref.read(walletProvider).valueOrNull?.balance ?? 0.0;
      if (currentBal < payableFee) {
        final isAr = ref.read(isArabicProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isAr
                  ? 'رصيد محفظتك (${_money(currentBal)} ج.م) غير كافٍ لسداد ${_money(payableFee)} ج.م. يرجى شحن المحفظة أو اختيار وسيلة دفع أخرى.'
                  : 'Insufficient wallet balance (${_money(currentBal)} EGP). Please top up or choose another method.',
            ),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
    }

    setState(() => _booking = true);
    try {
      final appointment = await ref
          .read(appointmentsProvider.notifier)
          .bookNewAppointment(
            doctor: doctor,
            department: department,
            date: _selectedDate,
            timeSlot: _selectedSlot!,
            hospital: state.selectedHospital,
            patientId: (isPatient || staffSelfBooking)
                ? null
                : _selectedPatient?.id,
            paymentMethod: (wantsCard || wantsEWallet || wantsWallet) ? 'ONLINE' : 'RECEPTION',
          );
      if (!mounted) return;

      if (wantsWallet) {
        await ref
            .read(appointmentsProvider.notifier)
            .payAppointmentWithWallet(appointment.id);
        ref.invalidate(walletProvider);
        if (!mounted) return;
        final isAr = ref.read(isArabicProvider);
        await _showConfirmation(
          appointment,
          doctor,
          department,
          (isPatient || staffSelfBooking) ? null : _selectedPatient,
          staffSelfBooking: staffSelfBooking,
          paymentNoteAr: isAr ? 'تم السداد فورياً بنجاح وخصم ${_money(payableFee)} ج.م من رصيد محفظة التطبيق.' : null,
          paymentNoteEn: !isAr ? 'Paid instantly! ${_money(payableFee)} EGP deducted from your app wallet.' : null,
        );
      } else if (wantsCard || wantsEWallet) {
        _pendingAppointmentId = appointment.id;
        if (mounted) {
          context.push('/payment', extra: {
            'appointment': appointment,
            'amount': payableFee,
            'method': wantsEWallet ? 2 : 1, // 1: Card, 2: E-Wallets
          });
        }
      } else {
        await _showConfirmation(
          appointment,
          doctor,
          department,
          (isPatient || staffSelfBooking) ? null : _selectedPatient,
          staffSelfBooking: staffSelfBooking,
        );
      }
      if (!mounted) return;
      setState(() {
        _selectedSlot = null;
        _lastSlotKey = null;
      });
      _loadSlots();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString()),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _booking = false);
    }
  }

  Future<void> _showPaymentPendingDialog(
    AppointmentModel appointment,
    String checkoutUrl,
  ) async {
    final isAr = ref.read(isArabicProvider);
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> verify() async {
              setDialogState(() => _checkingPayment = true);
              try {
                final data = await ref
                    .read(appointmentsProvider.notifier)
                    .appointmentPaymentStatus(appointment.id);
                if (!mounted) return;
                if (data['status']?.toString().toUpperCase() == 'PAID') {
                  _pendingAppointmentId = null;
                  if (dialogContext.mounted) Navigator.of(dialogContext).pop();
                  await _showPaidDialog(appointment);
                } else {
                  _showSnack(
                    isAr
                        ? 'لم يصل تأكيد الدفع بعد. أكمل الدفع في المتصفح ثم حاول مرة أخرى.'
                        : 'Payment is not confirmed yet. Finish the payment in the browser and try again.',
                  );
                }
              } catch (error) {
                if (mounted) _showSnack(error.toString(), error: true);
              } finally {
                if (mounted) setDialogState(() => _checkingPayment = false);
              }
            }

            return AlertDialog(
              title: Row(
                children: [
                  const Icon(
                    LucideIcons.creditCard,
                    color: AppColors.electricCyan,
                    size: 24,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      isAr ? 'أكمل الدفع الإلكتروني' : 'Complete online payment',
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isAr
                        ? 'تم حفظ الحجز. أكمل الدفع في صفحة Stripe الآمنة، ثم ارجع لهذه الشاشة واضغط "تحقق من الدفع".'
                        : 'Your booking is saved. Complete the payment on the secure Stripe page, then return here and tap "Verify payment".',
                    style: const TextStyle(fontSize: 12.5, height: 1.5),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    isAr
                        ? 'الموعد محفوظ مؤقتاً. إذا لم يكتمل الدفع يمكنك سداده عند الاستقبال.'
                        : 'The slot is reserved. If payment does not complete, you can pay at reception.',
                    style: const TextStyle(fontSize: 11, height: 1.5),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(dialogContext).pop();
                  },
                  child: Text(isAr ? 'لاحقاً' : 'Later'),
                ),
                TextButton(
                  onPressed: () => launchUrl(
                    Uri.parse(checkoutUrl),
                    mode: LaunchMode.externalApplication,
                  ),
                  child: Text(isAr ? 'فتح صفحة الدفع' : 'Open payment page'),
                ),
                FilledButton(
                  onPressed: _checkingPayment ? null : verify,
                  child: _checkingPayment
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(isAr ? 'تحقق من الدفع' : 'Verify payment'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _checkPendingPayment({bool silent = false}) async {
    final appointmentId = _pendingAppointmentId;
    if (appointmentId == null || _checkingPayment) return;
    setState(() => _checkingPayment = true);
    try {
      final data = await ref
          .read(appointmentsProvider.notifier)
          .appointmentPaymentStatus(appointmentId);
      if (!mounted) return;
      if (data['status']?.toString().toUpperCase() == 'PAID') {
        _pendingAppointmentId = null;
        AppointmentModel? appointment;
        for (final item in ref.read(appointmentsProvider).appointments) {
          if (item.id == appointmentId) {
            appointment = item;
            break;
          }
        }
        if (appointment != null) await _showPaidDialog(appointment);
      } else if (!silent) {
        _showSnack(
          ref.read(isArabicProvider)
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

  Future<void> _showPaidDialog(AppointmentModel appointment) async {
    final isAr = ref.read(isArabicProvider);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          children: [
            const Icon(
              LucideIcons.badgeCheck,
              color: AppColors.success,
              size: 24,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                isAr ? 'تم الدفع بنجاح' : 'Payment successful',
              ),
            ),
          ],
        ),
        content: Text(
          isAr
              ? 'تم تأكيد دفع الموعد. سيظهر الموعد كمدفوع في قائمتك.'
              : 'Your appointment payment is confirmed and the booking now shows as paid.',
          style: const TextStyle(fontSize: 12.5, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              context.push('/appointments');
            },
            child: Text(isAr ? 'مواعيدي' : 'My appointments'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(isAr ? 'حسناً' : 'Done'),
          ),
        ],
      ),
    );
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

  Future<void> _showConfirmation(
    AppointmentModel appointment,
    DoctorModel doctor,
    DepartmentModel department,
    PatientSummary? patient, {
    bool staffSelfBooking = false,
    String? paymentNoteAr,
    String? paymentNoteEn,
  }) async {
    final isAr = ref.read(isArabicProvider);
    final reference = appointment.id.length > 8
        ? appointment.id.substring(0, 8)
        : appointment.id;
    final originalAmount = appointment.paymentOriginalAmount ??
        appointment.fee;
    final payableAmount = appointment.paymentAmount ??
        (staffSelfBooking ? originalAmount / 2 : originalAmount);
    final discountAmount = appointment.paymentDiscount ??
        (originalAmount - payableAmount > 0 ? originalAmount - payableAmount : 0);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          children: [
            const Icon(
              LucideIcons.checkCircle2,
              color: AppColors.success,
              size: 24,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(isAr ? 'تم تأكيد الحجز' : 'Appointment confirmed'),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isAr
                  ? 'تم تسجيل الموعد في قاعدة بيانات المستشفى.'
                  : 'The appointment was saved to the hospital database.',
              style: const TextStyle(fontSize: 12.5),
            ),
            const SizedBox(height: 14),
            if (staffSelfBooking)
              _confirmRow(
                LucideIcons.badgePercent,
                isAr ? 'أنت — حجز كادر بخصم 50%' : 'You — 50% staff booking',
              )
            else if (patient != null)
              _confirmRow(
                LucideIcons.userCheck,
                isAr ? 'المريض: ${patient.name}' : 'Patient: ${patient.name}',
              ),
            _confirmRow(LucideIcons.user, doctor.localizedName(isAr)),
            _confirmRow(
              LucideIcons.stethoscope,
              department.localizedName(isAr),
            ),
            _confirmRow(
              LucideIcons.calendarDays,
              '${_dateLabel(_selectedDate, isAr)} • ${_selectedSlot == null ? _displayTime(appointment.dateTime) : _displayTimeString(_selectedSlot!, isAr)}',
            ),
            if (appointment.hospitalName != null) ...[
              _confirmRow(LucideIcons.building2, appointment.hospitalName!),
            ],
            if (appointment.id.isNotEmpty) ...[
              _confirmRow(
                LucideIcons.hash,
                isAr ? 'مرجع الحجز: $reference' : 'Booking ref: $reference',
              ),
            ],
            if (staffSelfBooking) ...[
              _confirmRow(
                LucideIcons.receipt,
                isAr
                    ? 'قيمة الكشف: ${_money(originalAmount)} جنيه'
                    : 'Consultation fee: ${_money(originalAmount)} EGP',
              ),
              _confirmRow(
                LucideIcons.badgePercent,
                isAr
                    ? 'خصم الكادر 50%: -${_money(discountAmount)} جنيه'
                    : 'Staff discount 50%: -${_money(discountAmount)} EGP',
              ),
              _confirmRow(
                LucideIcons.wallet,
                isAr
                    ? 'المبلغ المستحق: ${_money(payableAmount)} جنيه'
                    : 'Amount due: ${_money(payableAmount)} EGP',
              ),
            ],
            _confirmRow(
              LucideIcons.creditCard,
              isAr
                  ? (appointment.paymentMethod?.toUpperCase() == 'WALLET'
                        ? 'الدفع من محفظة التطبيق'
                        : (appointment.paymentMethod?.toUpperCase() == 'ONLINE' ||
                              appointment.paymentMethod?.toUpperCase() == 'PAYMOB' ||
                              appointment.paymentMethod?.toUpperCase() == 'STRIPE'
                              ? 'الدفع أونلاين عبر Paymob مصر'
                              : 'الدفع عند الاستقبال'))
                  : (appointment.paymentMethod?.toUpperCase() == 'WALLET'
                        ? 'Paid from In-App Wallet'
                        : (appointment.paymentMethod?.toUpperCase() == 'ONLINE' ||
                              appointment.paymentMethod?.toUpperCase() == 'PAYMOB' ||
                              appointment.paymentMethod?.toUpperCase() == 'STRIPE'
                              ? 'Online payment (Paymob Egypt)'
                              : 'Pay at reception')),
            ),
            const SizedBox(height: 12),
            Text(
              paymentNoteAr != null || paymentNoteEn != null
                  ? (isAr ? paymentNoteAr! : paymentNoteEn!)
                  : staffSelfBooking
                  ? (isAr
                        ? 'تم تطبيق خصم الكادر 50% على قيمة الكشف. يمكنك تسجيل الوصول من الاستقبال يوم الزيارة.'
                        : 'Your 50% staff discount was applied. Check in at reception on the visit day.')
                  : patient == null
                  ? (isAr
                        ? 'يمكنك تسجيل الوصول من الاستقبال عند الحضور، وسيظهر الموعد في قائمة مواعيدك.'
                        : 'Check in at reception when you arrive; the appointment is now in your list.')
                  : (isAr
                        ? 'تم حفظ الموعد في ملف المريض. يمكن للاستقبال تسجيل وصوله في يوم الزيارة.'
                        : 'The appointment is saved to the patient’s file. Reception can check them in on the visit day.'),
              style: TextStyle(
                fontSize: 11,
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppColors.textDarkSecondary
                    : AppColors.textLightSecondary,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              context.push('/appointments');
            },
            child: Text(
              patient == null
                  ? (isAr ? 'مواعيدي' : 'My appointments')
                  : (isAr ? 'مواعيد المرضى' : 'Appointments'),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(isAr ? 'حسناً' : 'Done'),
          ),
        ],
      ),
    );
  }

  Widget _confirmRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 15, color: AppColors.electricCyan),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 12))),
        ],
      ),
    );
  }

  DepartmentModel? _selectedDepartment(AppointmentsState state) {
    for (final department in state.departments) {
      if (department.id == _departmentId) return department;
    }
    return null;
  }

  DoctorModel? _selectedDoctor(AppointmentsState state) {
    for (final doctor in state.doctors) {
      if (doctor.id == _doctorId) return doctor;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final state = ref.watch(appointmentsProvider);
    final role = ref.watch(authProvider).user?.role ?? 'patient';
    final isPatient = role == 'patient';
    final selfBooking = !isPatient && _selfBooking;
    final muted = isDark
        ? AppColors.textDarkSecondary
        : AppColors.textLightSecondary;
    final text = isDark
        ? AppColors.textDarkPrimary
        : AppColors.textLightPrimary;

    ref.listen<AppointmentsState>(appointmentsProvider, (previous, next) {
      if (previous?.isCatalogLoading == true &&
              next.isCatalogLoading == false ||
          previous?.selectedHospitalId != next.selectedHospitalId) {
        _scheduleSync(next);
      }
    });

    if (state.hospitals.isNotEmpty &&
        !state.isCatalogLoading &&
        _departmentId == null) {
      _scheduleSync(state);
    }

    return LiquidGlassBackground(
      child: RefreshIndicator(
        onRefresh: () async {
          await ref.read(appointmentsProvider.notifier).loadHospitals();
          await ref
              .read(appointmentsProvider.notifier)
              .fetchAppointmentsFromBackend();
        },
        child: SingleChildScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            context.isMobile ? 16 : 28,
            context.isMobile ? 20 : 28,
            context.isMobile ? 16 : 28,
            context.isMobile ? 168 : 28,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 10,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              isAr
                                  ? (selfBooking
                                        ? 'حجز موعد لنفسي'
                                        : 'احجز موعداً')
                                  : (selfBooking
                                        ? 'Book appointment for myself'
                                        : 'Book an appointment'),
                              style: TextStyle(
                                fontSize: context.isMobile ? 24 : 30,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.6,
                                color: text,
                              ),
                            ),
                            if (selfBooking)
                              PulseBadge(
                                label: isAr
                                    ? 'خصم الكادر 50%'
                                    : '50% OFF',
                                variant: PulseBadgeVariant.success,
                                icon: LucideIcons.badgePercent,
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isAr
                              ? (selfBooking
                                    ? 'جدولة زيارتك الطبية الخاصة في المستشفى.'
                                    : 'اختر المستشفى والطبيب والوقت المناسب لك.')
                              : (selfBooking
                                    ? 'Schedule your own hospital visit'
                                    : 'Choose your preferred hospital, doctor and time.'),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton.filledTonal(
                    tooltip: isAr ? 'تحديث البيانات' : 'Refresh data',
                    onPressed: state.isCatalogLoading
                        ? null
                        : () async {
                            await ref
                                .read(appointmentsProvider.notifier)
                                .loadHospitals();
                          },
                    icon: state.isCatalogLoading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(LucideIcons.refreshCw, size: 19),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (state.error != null) ...[
                _errorBanner(state.error!, isAr, () {
                  ref.read(appointmentsProvider.notifier).loadHospitals();
                }),
                const SizedBox(height: 14),
              ],
              if (state.hospitals.isEmpty && state.isCatalogLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 80),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (state.hospitals.isEmpty)
                _emptyCatalog(isAr, muted)
              else
                ..._content(context, isAr, state, text, muted, isPatient),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _selectDoctorFromAnyHospital(
    DoctorModel item,
    AppointmentsState state,
  ) async {
    final targetHospId = item.hospitalId.trim();
    if (targetHospId.isNotEmpty && targetHospId != state.selectedHospitalId) {
      await ref.read(appointmentsProvider.notifier).selectHospital(targetHospId);
      if (!mounted) return;
    }
    setState(() {
      if (item.departmentId.isNotEmpty) {
        _departmentId = item.departmentId;
      }
      _doctorId = item.id;
      _selectedSlot = null;
      _slots = const [];
      _slotError = null;
      _lastSlotKey = '${item.id}|${_dateKey(_selectedDate)}';
    });
    _loadSlots();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _dateSlotSectionKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  Future<void> _pickMoreDate(BuildContext context, bool isAr) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate.isBefore(now) ? now : _selectedDate,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 60)),
      helpText: isAr ? 'اختر تاريخ الموعد' : 'Select appointment date',
    );
    if (picked != null && mounted) {
      _selectDate(DateTime(picked.year, picked.month, picked.day));
    }
  }

  List<Widget> _content(
    BuildContext context,
    bool isAr,
    AppointmentsState state,
    Color text,
    Color muted,
    bool isPatient,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final directoryState = ref.watch(doctorsDirectoryProvider);
    final departments = state.departments;
    final department = _selectedDepartment(state);
    final query = _unifiedQuery.trim().toLowerCase();

    final matchingHospitals = query.isEmpty
        ? state.hospitals
        : state.hospitals.where((h) {
            final hay =
                '${h.nameEn} ${h.nameAr} ${h.cityEn} ${h.cityAr} ${h.addressEn} ${h.addressAr}'
                    .toLowerCase();
            return hay.contains(query);
          }).toList();

    final matchingDepartments = query.isEmpty
        ? departments
        : departments.where((d) {
            final hay = '${d.nameAr} ${d.nameEn} ${d.code}'.toLowerCase();
            return hay.contains(query);
          }).toList();

    List<DoctorModel> doctors;
    if (query.isNotEmpty) {
      final combined = <String, DoctorModel>{};
      for (final d in state.doctors) {
        combined[d.id] = d;
      }
      for (final d in directoryState.doctors) {
        combined.putIfAbsent(d.id, () => d);
      }
      doctors = combined.values.where((doc) {
        final deptObj = departments
            .where((d) => d.id == doc.departmentId)
            .cast<DepartmentModel?>()
            .firstWhere((_) => true, orElse: () => null);
        final hospObj = state.hospitals
            .where((h) => h.id == doc.hospitalId)
            .cast<HospitalModel?>()
            .firstWhere((_) => true, orElse: () => null);
        final hay = [
          doc.nameAr,
          doc.nameEn,
          doc.titleAr,
          doc.titleEn,
          doc.departmentNameAr,
          doc.departmentNameEn,
          doc.departmentCode,
          deptObj?.nameAr ?? '',
          deptObj?.nameEn ?? '',
          doc.hospitalName,
          hospObj?.nameEn ?? '',
          hospObj?.nameAr ?? '',
          hospObj?.cityEn ?? '',
          hospObj?.cityAr ?? '',
        ].join(' ').toLowerCase();
        return hay.contains(query);
      }).toList();
    } else if (_showAllDepartments || department == null) {
      doctors = state.doctors;
    } else {
      doctors = state.doctors
          .where((doctor) => doctor.departmentId == department.id)
          .toList();
    }

    final doctor = _selectedDoctor(state);
    final selfBooking = !isPatient && _selfBooking;

    final selection = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!isPatient) ...[
          _staffBookingModeSelector(isAr, text, muted),
          const SizedBox(height: 14),
          if (!_selfBooking) ...[
            _patientSearchSection(isAr, text, muted),
            const SizedBox(height: 18),
          ],
        ],
        // 1. Clean Unified Search Input (Doctor Name, Specialty, or Hospital)
        _buildUnifiedSearchBar(
          isAr: isAr,
          isDark: isDark,
          text: text,
          muted: muted,
          matchingHospitals: matchingHospitals,
          selectedHospitalId: state.selectedHospitalId,
        ),
        const SizedBox(height: 16),

        _buildStepIndicator(
          isAr: isAr,
          state: state,
          doctor: doctor,
          text: text,
          muted: muted,
        ),
        const SizedBox(height: 18),

        // 1. Select Hospital Card
        _buildHospitalShowcaseCard(
          isAr: isAr,
          isDark: isDark,
          state: state,
          text: text,
          muted: muted,
        ),
        const SizedBox(height: 14),

        // 2. Select Department Grid
        _buildDepartmentGridSection(
          isAr: isAr,
          isDark: isDark,
          state: state,
          departments: matchingDepartments.isNotEmpty
              ? matchingDepartments
              : departments,
          text: text,
          muted: muted,
        ),
        const SizedBox(height: 14),

        // 3. Available Doctors Cards
        _buildAvailableDoctorsSection(
          isAr: isAr,
          isDark: isDark,
          state: state,
          doctors: doctors,
          selectedDoctor: doctor,
          selfBooking: selfBooking,
          text: text,
          muted: muted,
        ),
        const SizedBox(height: 14),

        // 5. Choose Date & Available Time Slots Grid
        Container(
          key: _dateSlotSectionKey,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? Colors.white.withAlpha(7) : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isDark ? Colors.white12 : const Color(0xFFE6F2FB),
            ),
            boxShadow: isDark
                ? null
                : [
                    BoxShadow(
                      color: const Color(0xFF2A6FA8).withValues(alpha: 0.07),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE3F8F6),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      LucideIcons.calendarDays,
                      size: 17,
                      color: Color(0xFF0E9AA6),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isAr ? 'اختر التاريخ والوقت' : 'Choose date & time',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w900,
                            color: text,
                          ),
                        ),
                        Text(
                          doctor != null
                              ? (isAr
                                    ? 'مواعيد ${doctor.localizedName(true)}'
                                    : 'Schedule for ${doctor.localizedName(false)}')
                              : (isAr
                                    ? 'حدد يوم الزيارة المناسب لك'
                                    : 'Pick your preferred visit date'),
                          style: TextStyle(fontSize: 11, color: muted),
                        ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => _pickMoreDate(context, isAr),
                    icon: const Icon(LucideIcons.calendarSearch, size: 15),
                    label: Text(
                      isAr ? 'تواريخ أخرى' : 'More dates',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 70,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: 14,
                  separatorBuilder: (context, index) =>
                      const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final date = DateTime.now().add(Duration(days: index));
                    final normalized = DateTime(date.year, date.month, date.day);
                    final selected =
                        _dateKey(normalized) == _dateKey(_selectedDate);
                    final topLabel = index == 0
                        ? (isAr ? 'اليوم' : 'Today')
                        : index == 1
                        ? (isAr ? 'غداً' : 'Tomorrow')
                        : _weekdayLabel(date, isAr);
                    return InkWell(
                      borderRadius: BorderRadius.circular(13),
                      onTap: () => _selectDate(normalized),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        width: 78,
                        padding: const EdgeInsets.symmetric(
                          vertical: 8,
                          horizontal: 6,
                        ),
                        decoration: BoxDecoration(
                          gradient: selected
                              ? const LinearGradient(
                                  colors: [Color(0xFF17C3B8), Color(0xFF0E9AA6)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                )
                              : null,
                          color: selected
                              ? null
                              : (isDark
                                    ? Colors.white.withAlpha(8)
                                    : const Color(0xFFF6FAFD)),
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(
                            color: selected
                                ? AppColors.aqua
                                : (isDark
                                      ? Colors.white12
                                      : const Color(0xFFDCEAF8)),
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              topLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10.5,
                                color: selected ? Colors.white : muted,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${date.day} ${_monthLabel(date, isAr)}',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w900,
                                color: selected ? Colors.white : text,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.navy.withAlpha(20),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      LucideIcons.clock,
                      size: 18,
                      color: AppColors.aqua,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isAr ? 'اختر الوقت المتاح' : 'Choose time',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            color: text,
                          ),
                        ),
                        Text(
                          isAr
                              ? 'الأوقات المتاحة ليوم ${_dateLabel(_selectedDate, true)}'
                              : 'Available time slots for ${_dateLabel(_selectedDate, false)}',
                          style: TextStyle(fontSize: 11, color: muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_slotsLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 18),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_slotError != null)
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _slotError!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.rose,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        _lastSlotKey = '$_doctorId|${_dateKey(_selectedDate)}';
                        _loadSlots();
                      },
                      child: Text(isAr ? 'إعادة المحاولة' : 'Retry'),
                    ),
                  ],
                )
              else if (_slots.isEmpty)
                Text(
                  isAr
                      ? 'لا توجد أوقات متاحة لهذا الطبيب في هذا اليوم. جرّب يوماً آخر.'
                      : 'No slots available for this doctor on this day. Try another date.',
                  style: TextStyle(fontSize: 12, color: muted),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _slots.map((slot) {
                    final selected = slot.start == _selectedSlot;
                    final available = slot.available;
                    return InkWell(
                      onTap: available
                          ? () => setState(() => _selectedSlot = slot.start)
                          : null,
                      borderRadius: BorderRadius.circular(11),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          gradient: selected
                              ? const LinearGradient(
                                  colors: [Color(0xFF17C3B8), Color(0xFF0E9AA6)],
                                )
                              : null,
                          color: selected
                              ? null
                              : (isDark
                                    ? Colors.white.withAlpha(available ? 10 : 4)
                                    : (available
                                          ? const Color(0xFFF6FAFD)
                                          : const Color(0xFFF1F5F9))),
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(
                            color: selected
                                ? AppColors.aqua
                                : (isDark
                                      ? Colors.white12
                                      : const Color(0xFFDCEAF8)),
                          ),
                        ),
                        child: Text(
                          _displayTimeString(slot.start, isAr),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: selected
                                ? FontWeight.w900
                                : FontWeight.w700,
                            color: selected
                                ? Colors.white
                                : (available ? text : muted.withAlpha(110)),
                            decoration: available
                                ? TextDecoration.none
                                : TextDecoration.lineThrough,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
            ],
          ),
        ),
      ],
    );

    final summary = PulseLiquidGlass(
      level: GlassLevel.medium,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: const BoxDecoration(
                  color: AppColors.teal,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Text(
                  '1',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isAr ? 'ملخص الموعد' : 'Appointment summary',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: text,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // 4-Column Visual Appointment Summary Strip (matching the new design)
          _buildFourColumnSummaryStrip(
            isAr: isAr,
            isDark: isDark,
            hospitalName: state.selectedHospital?.localizedName(isAr) ?? '—',
            departmentName:
                department?.localizedName(isAr) ??
                doctor?.localizedDepartment(isAr) ??
                '—',
            doctorName: doctor?.localizedName(isAr) ?? '—',
            dateAndSlot: _selectedSlot == null
                ? _dateLabel(_selectedDate, isAr)
                : '${_weekdayLabel(_selectedDate, isAr)} ${_selectedDate.day} ${_monthLabel(_selectedDate, isAr)}\n${_displayTimeString(_selectedSlot!, isAr)}',
            text: text,
            muted: muted,
          ),
          const SizedBox(height: 14),
          if (selfBooking)
            _summaryRow(
              LucideIcons.badgePercent,
              isAr ? 'أنت — خصم الكادر 50%' : 'You — 50% staff discount',
              muted,
            )
          else if (!isPatient)
            _summaryRow(
              LucideIcons.userCheck,
              _selectedPatient?.name ??
                  (isAr ? 'لم يتم اختيار المريض' : 'No patient selected'),
              muted,
            ),
          const SizedBox(height: 6),
          if (selfBooking) ...[
            _staffDiscountBanner(isAr, doctor),
            const SizedBox(height: 10),
          ],
          _paymentSection(
            isAr: isAr,
            state: state,
            doctor: doctor,
            isPatient: isPatient,
            selfBooking: selfBooking,
            text: text,
            muted: muted,
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: PulseButton(
              text: isAr ? 'متابعة الحجز' : 'Continue',
              icon: LucideIcons.arrowRight,
              isLoading: _booking || _checkingPayment,
              onPressed: _booking || _checkingPayment
                  ? null
                  : () => _handleContinueBooking(state, isPatient),
            ),
          ),
          if (selfBooking) ...[
            const SizedBox(height: 10),
            Center(
              child: Text(
                isAr
                    ? 'يبقى حسابك كطبيب منفصلاً تماماً عن ملف زيارتك كمرضي.'
                    : 'Your doctor account remains separate from your patient visit.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: muted,
                ),
              ),
            ),
          ],
        ],
      ),
    );

    if (!context.isDesktop) {
      return [
        selection,
        const SizedBox(height: 18),
        summary,
      ];
    }

    return [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 7,
            child: PulseLiquidGlass(
              level: GlassLevel.subtle,
              padding: const EdgeInsets.all(20),
              child: selection,
            ),
          ),
          const SizedBox(width: 18),
          Expanded(flex: 4, child: summary),
        ],
      ),
    ];
  }

  Widget _bookingCard({
    required bool isDark,
    required Widget child,
    EdgeInsetsGeometry padding = const EdgeInsets.all(14),
  }) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.06) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? Colors.white12 : const Color(0xFFE6F2FB),
        ),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: const Color(0xFF2A6FA8).withValues(alpha: 0.07),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
      ),
      child: child,
    );
  }

  Widget _sectionHeader({
    required IconData icon,
    required String title,
    required bool isAr,
    required Color text,
    required Color muted,
    String? subtitle,
    Widget? trailing,
  }) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: const Color(0xFFE3F8F6),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, size: 17, color: const Color(0xFF0E9AA6)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w900,
                  color: text,
                ),
              ),
              if (subtitle != null && subtitle.isNotEmpty)
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 11, color: muted),
                ),
            ],
          ),
        ),
        if (trailing != null) trailing,
      ],
    );
  }

  Widget _buildStepIndicator({
    required bool isAr,
    required AppointmentsState state,
    required DoctorModel? doctor,
    required Color text,
    required Color muted,
  }) {
    final completed = _selectedSlot != null;
    final activeStep = completed
        ? 4
        : (doctor != null ? 3 : (state.selectedHospital != null ? 2 : 1));
    const labelsEn = ['Hospital', 'Specialty', 'Doctor', 'Date & Time'];
    const labelsAr = ['المستشفى', 'التخصص', 'الطبيب', 'التاريخ والوقت'];
    final labels = isAr ? labelsAr : labelsEn;

    return Row(
      children: List.generate(4, (index) {
        final step = index + 1;
        final isDone = step < activeStep || completed;
        final isActive = step == activeStep && !completed;
        final color = isDone || isActive
            ? const Color(0xFF0FA3A3)
            : const Color(0xFFC7D8EC);
        return Expanded(
          child: Row(
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      gradient: isDone || isActive
                          ? const LinearGradient(
                              colors: [
                                Color(0xFF17C3B8),
                                Color(0xFF0E9AA6),
                              ],
                            )
                          : null,
                      color: isDone || isActive ? null : Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: color, width: 1.4),
                    ),
                    alignment: Alignment.center,
                    child: isDone
                        ? const Icon(
                            LucideIcons.check,
                            size: 14,
                            color: Colors.white,
                          )
                        : Text(
                            '$step',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: isActive ? Colors.white : color,
                            ),
                          ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    labels[index],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: isDone || isActive
                          ? FontWeight.w800
                          : FontWeight.w600,
                      color: isDone || isActive ? text : muted,
                    ),
                  ),
                ],
              ),
              if (index < 3)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 18),
                    child: Container(
                      height: 1.6,
                      color: isDone
                          ? const Color(0xFF17C3B8)
                          : const Color(0xFFDCEAF7),
                    ),
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildUnifiedSearchBar({
    required bool isAr,
    required bool isDark,
    required Color text,
    required Color muted,
    required List<HospitalModel> matchingHospitals,
    required String? selectedHospitalId,
  }) {
    final hasQuery = _unifiedQuery.trim().isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _unifiedSearchController,
          onChanged: (val) => setState(() => _unifiedQuery = val),
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            filled: true,
            fillColor: isDark ? const Color(0xFF0A1D35) : Colors.white,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            hintText: isAr
                ? 'ابحث باسم الطبيب، التخصص، أو المستشفى...'
                : 'Search by doctor name, department, or hospital...',
            hintStyle: TextStyle(fontSize: 13, color: muted),
            prefixIcon: const Icon(
              LucideIcons.search,
              size: 19,
              color: AppColors.aqua,
            ),
            suffixIcon: hasQuery
                ? IconButton(
                    icon: const Icon(LucideIcons.xCircle, size: 18),
                    onPressed: () {
                      _unifiedSearchController.clear();
                      setState(() => _unifiedQuery = '');
                    },
                  )
                : null,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(999),
              borderSide: BorderSide(
                color: isDark ? Colors.white12 : const Color(0xFFD5E6F3),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(999),
              borderSide: BorderSide(
                color: isDark ? Colors.white12 : const Color(0xFFD5E6F3),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(999),
              borderSide: const BorderSide(
                color: AppColors.aqua,
                width: 1.6,
              ),
            ),
          ),
        ),
        if (hasQuery && matchingHospitals.length == 1 && matchingHospitals.first.id != selectedHospitalId) ...[
          const SizedBox(height: 8),
          ActionChip(
            avatar: const Icon(
              LucideIcons.building2,
              size: 14,
              color: AppColors.aqua,
            ),
            label: Text(
              isAr
                  ? 'التبديل إلى ${matchingHospitals.first.localizedName(true)}'
                  : 'Switch to ${matchingHospitals.first.localizedName(false)}',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: text,
              ),
            ),
            onPressed: () => _changeHospital(matchingHospitals.first.id),
          ),
        ],
      ],
    );
  }

  Widget _buildHospitalShowcaseCard({
    required bool isAr,
    required bool isDark,
    required AppointmentsState state,
    required Color text,
    required Color muted,
  }) {
    final selectedHospital = state.selectedHospital;
    return _bookingCard(
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(
            icon: LucideIcons.building2,
            title: isAr ? 'اختر المستشفى' : 'Select hospital',
            subtitle: isAr
                ? 'ابدأ باختيار المستشفى ثم التخصص'
                : 'Start with your hospital, then specialty',
            isAr: isAr,
            text: text,
            muted: muted,
            trailing: state.hospitals.length > 1
                ? PopupMenuButton<String>(
                    tooltip: isAr ? 'تغيير المستشفى' : 'Change hospital',
                    onSelected: _changeHospital,
                    itemBuilder: (context) => state.hospitals
                        .map(
                          (hospital) => PopupMenuItem<String>(
                            value: hospital.id,
                            child: Row(
                              children: [
                                Icon(
                                  hospital.id == selectedHospital?.id
                                      ? LucideIcons.checkCircle2
                                      : LucideIcons.building2,
                                  size: 16,
                                  color: hospital.id == selectedHospital?.id
                                      ? AppColors.emerald
                                      : AppColors.teal,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    hospital.localizedName(isAr),
                                    style: TextStyle(
                                      fontWeight:
                                          hospital.id == selectedHospital?.id
                                          ? FontWeight.w900
                                          : FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE3F8F6),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            LucideIcons.arrowLeftRight,
                            size: 12,
                            color: Color(0xFF0E9AA6),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            isAr ? 'تغيير' : 'Change',
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0E9AA6),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : null,
          ),
          const SizedBox(height: 12),
        if (selectedHospital != null)
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: isDark ? Colors.white.withAlpha(7) : Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isDark ? Colors.white12 : const Color(0xFFDCEAF8),
              ),
              boxShadow: isDark
                  ? null
                  : [
                      BoxShadow(
                        color: AppColors.navy.withAlpha(10),
                        blurRadius: 14,
                        offset: const Offset(0, 5),
                      ),
                    ],
            ),
            child: Row(
              children: [
                Container(
                  width: 64,
                  height: 54,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF17C3B8), Color(0xFF0E9AA6)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    LucideIcons.building,
                    size: 28,
                    color: Colors.white.withAlpha(230),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        selectedHospital.localizedName(isAr),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          color: text,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(LucideIcons.mapPin, size: 13, color: muted),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              [
                                if (selectedHospital
                                    .localizedAddress(isAr)
                                    .isNotEmpty)
                                  selectedHospital.localizedAddress(isAr),
                                if (selectedHospital
                                    .localizedCity(isAr)
                                    .isNotEmpty)
                                  selectedHospital.localizedCity(isAr),
                              ].join(' • ').isNotEmpty
                                  ? [
                                      if (selectedHospital
                                          .localizedAddress(isAr)
                                          .isNotEmpty)
                                        selectedHospital.localizedAddress(isAr),
                                      if (selectedHospital
                                          .localizedCity(isAr)
                                          .isNotEmpty)
                                        selectedHospital.localizedCity(isAr),
                                    ].join(' • ')
                                  : (isAr ? 'القاهرة، مصر' : 'Cairo, Egypt'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 11.5, color: muted),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.emerald.withAlpha(24),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        LucideIcons.checkCircle2,
                        size: 13,
                        color: AppColors.emerald,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isAr ? 'محدد' : 'Selected',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.emerald,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDepartmentGridSection({
    required bool isAr,
    required bool isDark,
    required AppointmentsState state,
    required List<DepartmentModel> departments,
    required Color text,
    required Color muted,
  }) {
    return _bookingCard(
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(
            icon: LucideIcons.heartPulse,
            title: isAr ? 'اختر التخصص' : 'Select specialty',
            subtitle: isAr
                ? 'اختر القسم الطبي المناسب'
                : 'Choose the right medical department',
            isAr: isAr,
            text: text,
            muted: muted,
          ),
          const SizedBox(height: 12),
        if (departments.isEmpty && state.isCatalogLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: LinearProgressIndicator(),
          )
        else if (departments.isEmpty)
          Text(
            isAr
                ? 'لا توجد أقسام مسجلة لهذا المستشفى.'
                : 'No departments registered.',
            style: TextStyle(fontSize: 12, color: muted),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth >= 680 ? 4 : 4;
              final spacing = 10.0;
              final tileWidth =
                  (constraints.maxWidth - (spacing * (cols - 1))) / cols;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  for (final item in departments)
                    _buildDepartmentGridTile(
                      item: item,
                      isAr: isAr,
                      isDark: isDark,
                      selected:
                          !_showAllDepartments && item.id == _departmentId,
                      width: tileWidth,
                      text: text,
                      onTap: () {
                        setState(() => _showAllDepartments = false);
                        _selectDepartment(item.id, state);
                      },
                    ),
                  // "Others / All" card matching the uploaded design
                  InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () =>
                        setState(() => _showAllDepartments = !_showAllDepartments),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      width: tileWidth,
                      constraints: const BoxConstraints(minHeight: 96),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: _showAllDepartments
                            ? (isDark
                                  ? AppColors.navy.withAlpha(180)
                                  : const Color(0xFFEAF6FC))
                            : (isDark
                                  ? Colors.white.withAlpha(8)
                                  : Colors.white),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: _showAllDepartments
                              ? AppColors.aqua
                              : (isDark
                                    ? Colors.white12
                                    : const Color(0xFFE2EEF7)),
                          width: _showAllDepartments ? 1.6 : 1.0,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppColors.aqua.withAlpha(26),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              LucideIcons.moreHorizontal,
                              size: 20,
                              color: AppColors.navy,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            isAr ? 'الكل / أخرى' : 'Others / All',
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: text,
                              height: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDepartmentGridTile({
    required DepartmentModel item,
    required bool isAr,
    required bool isDark,
    required bool selected,
    required double width,
    required Color text,
    required VoidCallback onTap,
  }) {
    final palette = _departmentBadgeColors(item.code, item.iconName);
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: width,
        constraints: const BoxConstraints(minHeight: 96),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? (isDark
                    ? AppColors.navy.withAlpha(200)
                    : const Color(0xFFEAF6FC))
              : (isDark ? Colors.white.withAlpha(8) : Colors.white),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected
                ? palette.fg
                : (isDark ? Colors.white12 : const Color(0xFFE2EEF7)),
            width: selected ? 1.8 : 1.0,
          ),
          boxShadow: isDark
              ? null
              : [
                  BoxShadow(
                    color: AppColors.navy.withAlpha(selected ? 18 : 8),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: palette.bg,
                shape: BoxShape.circle,
              ),
              child: Icon(
                _departmentIcon(item.iconName),
                size: 20,
                color: palette.fg,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              item.localizedName(isAr),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w900 : FontWeight.w800,
                color: text,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  ({Color bg, Color fg}) _departmentBadgeColors(String code, String iconName) {
    final upper = code.toUpperCase();
    if (upper == 'CARD' || iconName == 'heart') {
      return (bg: const Color(0xFFFFE4E6), fg: const Color(0xFFE11D48));
    }
    if (upper == 'DERM' || iconName == 'sparkles') {
      return (bg: const Color(0xFFE0F2FE), fg: const Color(0xFF0284C7));
    }
    if (upper == 'GEN' || iconName == 'stethoscope') {
      return (bg: const Color(0xFFCCFBF1), fg: const Color(0xFF0D9488));
    }
    if (upper == 'PEDS' || iconName == 'baby') {
      return (bg: const Color(0xFFE0E7FF), fg: const Color(0xFF4F46E5));
    }
    if (upper == 'ORTH' || iconName == 'bone') {
      return (bg: const Color(0xFFFEF3C7), fg: const Color(0xFFD97706));
    }
    if (upper == 'NEUR' || iconName == 'brain') {
      return (bg: const Color(0xFFF3E8FF), fg: const Color(0xFF7C3AED));
    }
    if (upper == 'OPTH' || iconName == 'eye') {
      return (bg: const Color(0xFFD1FAE5), fg: const Color(0xFF059669));
    }
    return (bg: const Color(0xFFE0F2FE), fg: AppColors.navy);
  }

  Widget _buildAvailableDoctorsSection({
    required bool isAr,
    required bool isDark,
    required AppointmentsState state,
    required List<DoctorModel> doctors,
    required DoctorModel? selectedDoctor,
    required bool selfBooking,
    required Color text,
    required Color muted,
  }) {
    return _bookingCard(
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(
            icon: LucideIcons.stethoscope,
            title: isAr ? 'اختر الطبيب' : 'Select doctor',
            subtitle: isAr
                ? '${doctors.length} طبيب متاح'
                : '${doctors.length} doctor${doctors.length == 1 ? '' : 's'} available',
            isAr: isAr,
            text: text,
            muted: muted,
          ),
          const SizedBox(height: 10),
        if (doctors.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: isDark ? Colors.white.withAlpha(6) : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark ? Colors.white12 : const Color(0xFFDCEAF8),
              ),
            ),
            child: Text(
              isAr
                  ? 'لا يوجد أطباء مطابقون للبحث الحالي. جرّب اختيار الكل أو تعديل كلمة البحث.'
                  : 'No matching doctors found. Try selecting All specialties or clearing the search.',
              style: TextStyle(fontSize: 12, color: muted),
            ),
          )
        else
          ...doctors.map((item) {
            final selected = item.id == _doctorId;
            final deptObj = state.departments
                .where((d) => d.id == item.departmentId)
                .cast<DepartmentModel?>()
                .firstWhere((_) => true, orElse: () => null);
            final deptLabel = deptObj != null
                ? deptObj.localizedName(isAr)
                : item.localizedDepartment(isAr);
            final hospObj = state.hospitals
                .where((h) => h.id == item.hospitalId)
                .cast<HospitalModel?>()
                .firstWhere((_) => true, orElse: () => null);
            final hospLabel = hospObj != null
                ? hospObj.localizedName(isAr)
                : (item.hospitalName.isNotEmpty
                      ? item.hospitalName
                      : (state.selectedHospital?.localizedName(isAr) ?? ''));
            final rawFee = item.fee;
            final displayFee = selfBooking ? (rawFee / 2) : rawFee;

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => _selectDoctorFromAnyHospital(item, state),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: selected
                        ? (isDark
                              ? const Color(0xFF0E294B)
                              : const Color(0xFFF0F9FF))
                        : (isDark ? Colors.white.withAlpha(8) : Colors.white),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: selected
                          ? AppColors.aqua
                          : (isDark
                                ? Colors.white12
                                : const Color(0xFFE2EEF7)),
                      width: selected ? 1.8 : 1.0,
                    ),
                    boxShadow: isDark
                        ? null
                        : [
                            BoxShadow(
                              color: AppColors.navy.withAlpha(
                                selected ? 18 : 8,
                              ),
                              blurRadius: 14,
                              offset: const Offset(0, 5),
                            ),
                          ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: selected
                                ? AppColors.aqua
                                : const Color(0xFFBAE6FD),
                            width: 2,
                          ),
                        ),
                        child: ClipOval(
                          child: Image.asset(
                            item.avatarAsset,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                Container(
                                  color: AppColors.aqua.withAlpha(28),
                                  alignment: Alignment.center,
                                  child: const Icon(
                                    LucideIcons.stethoscope,
                                    size: 22,
                                    color: AppColors.aqua,
                                  ),
                                ),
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
                                Flexible(
                                  child: Text(
                                    item.localizedName(isAr),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w900,
                                      color: text,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 5),
                                const Icon(
                                  Icons.verified,
                                  size: 15,
                                  color: AppColors.aqua,
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              deptLabel.isNotEmpty
                                  ? deptLabel
                                  : item.localizedTitle(isAr),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.aqua,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                if (hospLabel.isNotEmpty)
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        LucideIcons.building2,
                                        size: 11.5,
                                        color: muted,
                                      ),
                                      const SizedBox(width: 3),
                                      Text(
                                        hospLabel,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      LucideIcons.calendarClock,
                                      size: 11.5,
                                      color: muted,
                                    ),
                                    const SizedBox(width: 3),
                                    Text(
                                      '${_weekdayLabel(_selectedDate, isAr)}, ${_selectedDate.day} ${_monthLabel(_selectedDate, isAr)}'
                                      '${selected && _selectedSlot != null ? ' • ${_displayTimeString(_selectedSlot!, isAr)}' : ''}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: text.withAlpha(210),
                                      ),
                                    ),
                                  ],
                                ),
                                if (rawFee > 0)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.emerald.withAlpha(20),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      selfBooking
                                          ? '${_money(displayFee)} ${isAr ? 'ج.م (-50%)' : 'EGP (-50%)'}'
                                          : '${_money(displayFee)} ${isAr ? 'ج.م' : 'EGP'}',
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w900,
                                        color: AppColors.emerald,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: selected
                              ? AppColors.aqua
                              : AppColors.navy,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        onPressed: () =>
                            _selectDoctorFromAnyHospital(item, state),
                        child: Text(
                          selected
                              ? (isAr ? 'محدد ✓' : 'Selected')
                              : (isAr ? 'احجز' : 'Book'),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildFourColumnSummaryStrip({
    required bool isAr,
    required bool isDark,
    required String hospitalName,
    required String departmentName,
    required String doctorName,
    required String dateAndSlot,
    required Color text,
    required Color muted,
  }) {
    final items = [
      (
        icon: LucideIcons.building2,
        label: isAr ? 'المستشفى' : 'Hospital',
        value: hospitalName,
      ),
      (
        icon: LucideIcons.heartPulse,
        label: isAr ? 'التخصص' : 'Specialty',
        value: departmentName,
      ),
      (
        icon: LucideIcons.userCheck,
        label: isAr ? 'الطبيب' : 'Doctor',
        value: doctorName,
      ),
      (
        icon: LucideIcons.calendarCheck2,
        label: isAr ? 'الموعد' : 'Date & time',
        value: dateAndSlot,
      ),
    ];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withAlpha(6) : const Color(0xFFF7FBFF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? Colors.white12 : const Color(0xFFE6F2FB),
        ),
      ),
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE3F8F6),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(
                      items[i].icon,
                      size: 14,
                      color: const Color(0xFF0E9AA6),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    items[i].label,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: muted,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      items[i].value,
                      textAlign: TextAlign.end,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: text,
                        height: 1.25,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (i < items.length - 1)
              Divider(
                height: 1,
                thickness: 1,
                color: isDark ? Colors.white12 : const Color(0xFFEDF5FC),
              ),
          ],
        ],
      ),
    );
  }

  Widget _staffBookingModeSelector(bool isAr, Color text, Color muted) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.electricCyan.withAlpha(10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.electricCyan.withAlpha(40)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                LucideIcons.badgePercent,
                size: 17,
                color: AppColors.electricCyan,
              ),
              const SizedBox(width: 7),
              Text(
                isAr ? 'لمن هذا الحجز؟' : 'Who is this booking for?',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: text,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                selected: _selfBooking,
                onSelected: (_) => setState(() {
                  _selfBooking = true;
                  _selectedPatient = null;
                  _patientQuery = '';
                  _patientController.clear();
                }),
                avatar: const Icon(LucideIcons.user, size: 15),
                label: Text(isAr ? 'لنفسي — خصم 50%' : 'Myself — 50% off'),
              ),
              ChoiceChip(
                selected: !_selfBooking,
                onSelected: (_) => setState(() => _selfBooking = false),
                avatar: const Icon(LucideIcons.users, size: 15),
                label: Text(isAr ? 'لمريض آخر' : 'Another patient'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _selfBooking
                ? (isAr
                      ? 'خصم الكادر 50% يُطبق على قيمة الكشف تلقائياً.'
                      : 'The 50% staff discount is applied automatically.')
                : (isAr
                      ? 'حجز لمريض آخر بالسعر الكامل، ويُحصّل عند الاستقبال.'
                      : 'Bookings for another patient are at full price and collected at reception.'),
            style: TextStyle(fontSize: 10.5, color: muted),
          ),
        ],
      ),
    );
  }

  Widget _patientSearchSection(bool isAr, Color text, Color muted) {
    final selected = _selectedPatient;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(isAr ? 'المريض' : 'Patient', LucideIcons.userCheck, text),
        const SizedBox(height: 8),
        if (selected != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.emerald.withAlpha(14),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.emerald.withAlpha(60)),
            ),
            child: Row(
              children: [
                const Icon(
                  LucideIcons.userCheck,
                  size: 18,
                  color: AppColors.emerald,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        selected.name,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: text,
                        ),
                      ),
                      if (selected.phone.isNotEmpty ||
                          selected.email.isNotEmpty)
                        Text(
                          [
                            if (selected.phone.isNotEmpty) selected.phone,
                            if (selected.email.isNotEmpty) selected.email,
                          ].join(' • '),
                          style: TextStyle(fontSize: 10.5, color: muted),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: isAr ? 'تغيير المريض' : 'Change patient',
                  onPressed: () => setState(() => _selectedPatient = null),
                  icon: const Icon(LucideIcons.x, size: 17),
                ),
              ],
            ),
          )
        else ...[
          TextField(
            controller: _patientController,
            onChanged: _onPatientQueryChanged,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              isDense: true,
              hintText: isAr
                  ? 'ابحث بالاسم أو رقم الهاتف أو البريد...'
                  : 'Search by name, phone or email...',
              hintStyle: TextStyle(fontSize: 12.5, color: muted),
              prefixIcon: const Icon(
                LucideIcons.search,
                size: 18,
                color: AppColors.electricCyan,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          if (_patientQuery.length >= 2)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: ref
                  .watch(patientSearchProvider(_patientQuery))
                  .when(
                    loading: () => const LinearProgressIndicator(minHeight: 2),
                    error: (error, stackTrace) => Row(
                      children: [
                        Expanded(
                          child: Text(
                            isAr
                                ? 'تعذر البحث في ملفات المرضى. تحقق من صلاحية قراءة المرضى ثم أعد المحاولة.'
                                : 'Could not search patient records. Check patients:read permission and retry.',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.rose,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => ref.invalidate(
                            patientSearchProvider(_patientQuery),
                          ),
                          child: Text(isAr ? 'إعادة المحاولة' : 'Retry'),
                        ),
                      ],
                    ),
                    data: (patients) {
                      if (patients.isEmpty) {
                        return Text(
                          isAr
                              ? 'لا يوجد مريض مطابق. جرّب الاسم الكامل أو رقم الهاتف.'
                              : 'No matching patient. Try a full name or phone number.',
                          style: TextStyle(fontSize: 11.5, color: muted),
                        );
                      }
                      return Column(
                        children: patients.take(6).map((patient) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () => _selectPatient(patient),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 11,
                                  vertical: 9,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.electricCyan.withAlpha(8),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: AppColors.electricCyan.withAlpha(35),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      LucideIcons.user,
                                      size: 15,
                                      color: AppColors.electricCyan,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            patient.name,
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: text,
                                            ),
                                          ),
                                          if (patient.phone.isNotEmpty)
                                            Text(
                                              patient.phone,
                                              style: TextStyle(
                                                fontSize: 10,
                                                color: muted,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    Icon(
                                      LucideIcons.chevronLeft,
                                      size: 15,
                                      color: muted,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      );
                    },
                  ),
            ),
          const SizedBox(height: 6),
          Text(
            isAr
                ? 'ابحث واختر ملف المريض أولاً. الحجز يُسجَّل على ملفه في الخادم.'
                : 'Search and select the patient first. The booking is saved to their server file.',
            style: TextStyle(fontSize: 10.5, color: muted),
          ),
        ],
      ],
    );
  }

  Widget _sectionTitle(String title, IconData icon, Color text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.electricCyan),
        const SizedBox(width: 7),
        Text(
          title,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: text,
          ),
        ),
      ],
    );
  }

  Widget _summaryRow(IconData icon, String value, Color muted) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        children: [
          Icon(icon, size: 14, color: muted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(value, style: TextStyle(fontSize: 12, color: muted)),
          ),
        ],
      ),
    );
  }

  String _feeLabel(DoctorModel? doctor, bool isAr) {
    final fee = doctor?.fee ?? 0;
    if (fee <= 0) {
      return isAr ? 'حسب تسعيرة الطبيب' : 'Doctor fee';
    }
    return isAr ? '${_money(fee)} جنيه' : '${_money(fee)} EGP';
  }

  String _money(double value) {
    return value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(2);
  }

  Widget _staffDiscountBanner(bool isAr, DoctorModel? doctor) {
    final fee = doctor?.fee ?? 0;
    final payable = fee / 2;
    final originalLabel = fee > 0 ? _feeLabel(doctor, isAr) : null;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.emerald.withAlpha(26),
            AppColors.electricCyan.withAlpha(12),
          ],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.emerald.withAlpha(60)),
      ),
      child: Row(
        children: [
          const Icon(
            LucideIcons.badgePercent,
            size: 19,
            color: AppColors.emerald,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              isAr
                  ? 'خصم الكادر 50% — تدفع فقط ${_money(payable)} جنيه بدلاً من ${originalLabel ?? 'سعر الكشف'}.'
                  : '50% staff discount — pay only ${_money(payable)} EGP instead of ${originalLabel ?? 'the doctor fee'}.',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _paymentSection({
    required bool isAr,
    required AppointmentsState state,
    required DoctorModel? doctor,
    required bool isPatient,
    required bool selfBooking,
    required Color text,
    required Color muted,
  }) {
    final onlineEnabled =
        (isPatient || selfBooking) && state.onlinePaymentEnabled;
    final rawFee = doctor?.fee ?? 0.0;
    final payableFee = selfBooking ? (rawFee / 2) : rawFee;
    final discount = selfBooking ? (rawFee - payableFee) : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Numbered section title, wallet-style
        Row(
          children: [
            Container(
              width: 22,
              height: 22,
              decoration: const BoxDecoration(
                color: AppColors.teal,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const Text(
                '2',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              isAr ? 'طريقة الدفع' : 'Payment method',
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w900,
                color: text,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (isPatient || selfBooking) ...[
          // 1. App Wallet Option
          Builder(builder: (ctx) {
            final walletAsync = ref.watch(walletProvider);
            final walletBal = walletAsync.valueOrNull?.balance ?? 0.0;
            final hasEnough = walletBal >= payableFee;
            return _paymentOption(
              selected: _paymentMethod == 'WALLET',
              enabled: true,
              icon: LucideIcons.wallet,
              title: isAr ? 'رصيد محفظة التطبيق' : 'App Wallet Balance',
              subtitle: hasEnough
                  ? (isAr
                        ? 'الرصيد المتاح: ${_money(walletBal)} ج.م — سداد فوري مباشر'
                        : 'Available: ${_money(walletBal)} EGP — instant payment')
                  : (isAr
                        ? 'الرصيد المتاح: ${_money(walletBal)} ج.م (غير كافٍ — يلزم شحن المحفظة)'
                        : 'Available: ${_money(walletBal)} EGP (Insufficient balance)'),
              text: text,
              muted: muted,
              onTap: () => setState(() => _paymentMethod = 'WALLET'),
            );
          }),
          const SizedBox(height: 8),

          // 2. Card Payment Option
          _paymentOption(
            selected: _paymentMethod == 'ONLINE' && state.onlinePaymentEnabled,
            enabled: onlineEnabled,
            icon: LucideIcons.creditCard,
            title: isAr ? 'الدفع بالبطاقة البنكية' : 'Credit / Debit Card',
            subtitle: onlineEnabled
                ? (isAr
                      ? 'Visa • Mastercard • ميزة — تأكيد آمن وفوري للحجز'
                      : 'Visa • Mastercard • Meeza — secure instant confirmation')
                : (isAr
                      ? 'غير مفعّل على هذا الخادم'
                      : 'Not enabled on this server'),
            text: text,
            muted: muted,
            onTap: () => setState(() => _paymentMethod = 'ONLINE'),
          ),
          const SizedBox(height: 8),

          // 3. E-Wallets Option
          _paymentOption(
            selected: _paymentMethod == 'EWALLET' && state.onlinePaymentEnabled,
            enabled: onlineEnabled,
            icon: LucideIcons.smartphone,
            title: isAr ? 'المحافظ الإلكترونية الذكية' : 'Smart E-Wallets',
            subtitle: onlineEnabled
                ? (isAr
                      ? 'فودافون كاش، أورنج، اتصالات، WE، CIB'
                      : 'Vodafone, Orange, Etisalat, WE, CIB')
                : (isAr
                      ? 'غير مفعّل على هذا الخادم'
                      : 'Not enabled on this server'),
            text: text,
            muted: muted,
            onTap: () => setState(() => _paymentMethod = 'EWALLET'),
          ),
          const SizedBox(height: 8),
        ],
        _paymentOption(
          selected: !(isPatient || selfBooking) ||
              _paymentMethod == 'RECEPTION' ||
              ((_paymentMethod == 'ONLINE' || _paymentMethod == 'EWALLET') && !state.onlinePaymentEnabled),
          enabled: true,
          icon: LucideIcons.building2,
          title: isAr ? 'الدفع عند الاستقبال' : 'Pay at reception',
          subtitle: isAr
              ? 'نقداً أو بالبطاقة عند وصولك للمستشفى'
              : 'Cash or card when you arrive at the hospital',
          text: text,
          muted: muted,
          onTap: () => setState(() => _paymentMethod = 'RECEPTION'),
        ),
        if (!isPatient && !selfBooking) ...[
          const SizedBox(height: 8),
          Text(
            isAr
                ? 'الحجز من الاستقبال يُحصّل عند وصول المريض.'
                : 'Reception bookings are collected when the patient arrives.',
            style: TextStyle(fontSize: 10, color: muted, height: 1.4),
          ),
        ],
        const SizedBox(height: 12),
        // Secure payment banner (wallet pattern)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFE9F8F6),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFBEEBE5)),
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  LucideIcons.shieldCheck,
                  size: 17,
                  color: Color(0xFF0E9AA6),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAr ? 'دفع آمن ومشفّر' : 'Secure & encrypted payment',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w900,
                        color: text,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      isAr
                          ? 'لا نحتفظ ببيانات بطاقتك. تأكيد الحجز فور نجاح الدفع.'
                          : 'We never store card details. Your booking confirms instantly.',
                      style: TextStyle(fontSize: 10, color: muted, height: 1.35),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // Amount summary
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF7FBFF),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE6F2FB)),
          ),
          child: Column(
            children: [
              _amountRow(
                isAr ? 'قيمة الكشف' : 'Consultation fee',
                rawFee > 0
                    ? '${_money(rawFee)} ${isAr ? 'ج.م' : 'EGP'}'
                    : '—',
                text,
                muted,
              ),
              if (selfBooking && discount > 0) ...[
                const SizedBox(height: 6),
                _amountRow(
                  isAr ? 'خصم الكادر 50%' : '50% staff discount',
                  '- ${_money(discount)} ${isAr ? 'ج.م' : 'EGP'}',
                  const Color(0xFF0B8F6A),
                  muted,
                ),
              ],
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Divider(height: 1, color: Color(0xFFDCEAF7)),
              ),
              _amountRow(
                isAr ? 'المبلغ المستحق' : 'Amount due',
                rawFee > 0
                    ? '${_money(payableFee)} ${isAr ? 'ج.م' : 'EGP'}'
                    : '—',
                text,
                muted,
                emphasize: true,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _amountRow(
    String label,
    String value,
    Color text,
    Color muted, {
    bool emphasize = false,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: emphasize ? 12.5 : 11.5,
              fontWeight: emphasize ? FontWeight.w900 : FontWeight.w600,
              color: emphasize ? text : muted,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: emphasize ? 16 : 12,
            fontWeight: FontWeight.w900,
            color: emphasize ? AppColors.teal : text,
          ),
        ),
      ],
    );
  }

  Widget _paymentOption({
    required bool selected,
    required bool enabled,
    required IconData icon,
    required String title,
    required String subtitle,
    required Color text,
    required Color muted,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = enabled ? AppColors.teal : muted;
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF132238) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? accent
                : (isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : const Color(0xFFE6F2FB)),
            width: selected ? 1.8 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: selected
                    ? accent.withValues(alpha: 0.14)
                    : (isDark
                          ? Colors.white.withValues(alpha: 0.05)
                          : const Color(0xFFF2F8FD)),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, size: 19, color: accent),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: enabled ? text : muted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 10.2, color: muted, height: 1.35),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? accent : const Color(0xFFC7D8EC),
                  width: selected ? 5.5 : 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyCatalog(bool isAr, Color muted) {
    return PulseLiquidGlass(
      level: GlassLevel.subtle,
      padding: const EdgeInsets.all(28),
      child: Column(
        children: [
          const Icon(LucideIcons.building2, size: 38, color: AppColors.rose),
          const SizedBox(height: 10),
          Text(
            isAr
                ? 'تعذر تحميل المستشفيات. تأكد من تشغيل الخادم ثم أعد المحاولة.'
                : 'Could not load hospitals. Make sure the server is running and try again.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: muted),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () =>
                ref.read(appointmentsProvider.notifier).loadHospitals(),
            icon: const Icon(LucideIcons.refreshCw, size: 16),
            label: Text(isAr ? 'إعادة المحاولة' : 'Retry'),
          ),
        ],
      ),
    );
  }

  Widget _errorBanner(String message, bool isAr, VoidCallback retry) {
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
            onPressed: retry,
            child: Text(isAr ? 'إعادة المحاولة' : 'Retry'),
          ),
        ],
      ),
    );
  }

  String _dateKey(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  String _weekdayLabel(DateTime date, bool isAr) {
    const ar = ['اثن', 'ثلا', 'أرب', 'خمي', 'جمع', 'سبت', 'أحد'];
    const en = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return (isAr ? ar : en)[date.weekday - 1];
  }

  String _monthLabel(DateTime date, bool isAr) {
    const ar = [
      'ينا',
      'فبر',
      'مار',
      'أبر',
      'ماي',
      'يون',
      'يول',
      'أغس',
      'سبت',
      'أكت',
      'نوف',
      'ديس',
    ];
    const en = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return (isAr ? ar : en)[date.month - 1];
  }

  String _dateLabel(DateTime date, bool isAr) {
    return '${_weekdayLabel(date, isAr)} ${date.day} ${_monthLabel(date, isAr)} ${date.year}';
  }

  String _displayTimeString(String value, bool isAr) {
    final parts = value.split(':');
    if (parts.length < 2) return value;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return value;
    final period = hour >= 12 ? (isAr ? 'م' : 'PM') : (isAr ? 'ص' : 'AM');
    final displayHour = hour % 12 == 0 ? 12 : hour % 12;
    return '$displayHour:${minute.toString().padLeft(2, '0')} $period';
  }

  String _displayTime(DateTime date) {
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final period = date.hour >= 12 ? 'م' : 'ص';
    return '$hour:${date.minute.toString().padLeft(2, '0')} $period';
  }

  IconData _departmentIcon(String iconName) {
    switch (iconName) {
      case 'heart':
        return LucideIcons.heartPulse;
      case 'brain':
        return LucideIcons.brain;
      case 'bone':
        return LucideIcons.bone;
      case 'baby':
        return LucideIcons.baby;
      case 'eye':
        return LucideIcons.eye;
      case 'sparkles':
        return LucideIcons.sparkles;
      case 'activity':
        return LucideIcons.activity;
      default:
        return LucideIcons.stethoscope;
    }
  }
}
