import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/widgets/pulse_liquid_glass.dart';
import '../models/appointment_model.dart';
import '../providers/appointments_provider.dart';

Future<bool?> showRescheduleAppointmentSheet(
  BuildContext context, {
  required AppointmentModel appointment,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _RescheduleAppointmentSheet(appointment: appointment),
  );
}

class _RescheduleAppointmentSheet extends ConsumerStatefulWidget {
  final AppointmentModel appointment;

  const _RescheduleAppointmentSheet({required this.appointment});

  @override
  ConsumerState<_RescheduleAppointmentSheet> createState() =>
      _RescheduleAppointmentSheetState();
}

class _RescheduleAppointmentSheetState
    extends ConsumerState<_RescheduleAppointmentSheet> {
  late DateTime _selectedDate;
  String? _selectedSlot;
  List<AvailableSlot> _slots = const [];
  bool _slotsLoading = false;
  String? _slotError;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    // Default to tomorrow or current date if upcoming
    _selectedDate = widget.appointment.dateTime.isAfter(now)
        ? widget.appointment.dateTime
        : now.add(const Duration(days: 1));
    _loadSlots();
  }

  Future<void> _loadSlots() async {
    final doctorId = widget.appointment.doctorId;
    if (doctorId == null || doctorId.isEmpty) {
      // Fallback slots if doctor ID is missing
      setState(() {
        _slots = [
          const AvailableSlot(start: '09:00', end: '09:30', available: true),
          const AvailableSlot(start: '10:00', end: '10:30', available: true),
          const AvailableSlot(start: '11:00', end: '11:30', available: true),
          const AvailableSlot(start: '12:00', end: '12:30', available: true),
          const AvailableSlot(start: '13:00', end: '13:30', available: true),
          const AvailableSlot(start: '14:00', end: '14:30', available: true),
        ];
        _selectedSlot = _slots.first.start;
      });
      return;
    }

    setState(() {
      _slotsLoading = true;
      _slotError = null;
    });

    try {
      final slots = await ref
          .read(appointmentsProvider.notifier)
          .fetchAvailableSlots(doctorId, _selectedDate);
      if (!mounted) return;
      setState(() {
        _slots = slots;
        _slotsLoading = false;
        final available = slots.where((s) => s.available).toList();
        _selectedSlot = available.isNotEmpty ? available.first.start : null;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _slotsLoading = false;
        _slotError = err.toString();
      });
    }
  }

  Future<void> _submitReschedule() async {
    if (_selectedSlot == null || _submitting) return;
    final isAr = ref.read(isArabicProvider);
    setState(() => _submitting = true);

    try {
      await ref.read(appointmentsProvider.notifier).rescheduleAppointment(
            appointmentId: widget.appointment.id,
            newDate: _selectedDate,
            newSlot: _selectedSlot!,
          );
      if (!mounted) return;
      Navigator.of(context).pop(true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'تم تعديل موعد الكشف بنجاح إلى ${_formatDate(_selectedDate, isAr)} الساعة ${_formatSlot(_selectedSlot!, isAr)}'
                : 'Appointment rescheduled successfully to ${_formatDate(_selectedDate, isAr)} at ${_formatSlot(_selectedSlot!, isAr)}',
          ),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (err) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err.toString()),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = isDark ? Colors.white : const Color(0xFF0B2848);
    final muted = isDark ? Colors.white70 : const Color(0xFF6B7F96);

    final dates = List.generate(14, (i) {
      final now = DateTime.now();
      return DateTime(now.year, now.month, now.day).add(Duration(days: i));
    });

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.4 : 0.12),
            blurRadius: 30,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Grab handle
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white24 : const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Title Row
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.aqua.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      LucideIcons.calendarClock,
                      size: 20,
                      color: AppColors.aqua,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isAr ? 'تعديل موعد الكشف' : 'Reschedule Appointment',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: text,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.appointment.getLocalizedDoctorName(isAr),
                          style: TextStyle(fontSize: 12.5, color: muted),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(LucideIcons.x, size: 20),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Current Appointment Info banner
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withOpacity(0.04)
                      : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      LucideIcons.clock,
                      size: 16,
                      color: Color(0xFFF59E0B),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      isAr ? 'الموعد الحالي: ' : 'Current: ',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: muted,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        '${DateFormat('EEEE d MMMM', isAr ? 'ar' : 'en').format(widget.appointment.dateTime)} • ${DateFormat('hh:mm a', isAr ? 'ar' : 'en').format(widget.appointment.dateTime)}',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: text,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // 1. Step 1: Choose Date
              Text(
                isAr ? '1. اختر اليوم الجديد' : '1. Choose new date',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: text,
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 78,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: dates.length,
                  separatorBuilder: (_, index) => const SizedBox(width: 8),
                  itemBuilder: (context, idx) {
                    final d = dates[idx];
                    final isSelected = d.year == _selectedDate.year &&
                        d.month == _selectedDate.month &&
                        d.day == _selectedDate.day;
                    return InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        setState(() {
                          _selectedDate = d;
                          _selectedSlot = null;
                        });
                        _loadSlots();
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 64,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.teal
                              : (isDark
                                  ? Colors.white.withOpacity(0.05)
                                  : Colors.white),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.teal
                                : (isDark
                                    ? Colors.white12
                                    : const Color(0xFFE2E8F0)),
                            width: isSelected ? 1.8 : 1.0,
                          ),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: AppColors.teal.withOpacity(0.3),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ]
                              : null,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              DateFormat('E', isAr ? 'ar' : 'en').format(d),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: isSelected ? Colors.white70 : muted,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${d.day}',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: isSelected ? Colors.white : text,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 20),

              // 2. Step 2: Choose Slot
              Text(
                isAr ? '2. اختر التوقيت المناسب' : '2. Choose available slot',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: text,
                ),
              ),
              const SizedBox(height: 10),

              if (_slotsLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  ),
                )
              else if (_slots.isEmpty)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withOpacity(0.03)
                        : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(
                    child: Text(
                      isAr
                          ? 'لا توجد مواعيد متاحة في هذا اليوم. جرب اختيار يوم آخر.'
                          : 'No slots available on this date. Please pick another date.',
                      style: TextStyle(fontSize: 12.5, color: muted),
                    ),
                  ),
                )
              else
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: _slots.map((slot) {
                    final isSelected = _selectedSlot == slot.start;
                    final available = slot.available;
                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: available
                          ? () => setState(() => _selectedSlot = slot.start)
                          : null,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: !available
                              ? (isDark
                                  ? Colors.white.withOpacity(0.02)
                                  : const Color(0xFFF1F5F9))
                              : isSelected
                                  ? AppColors.teal
                                  : (isDark
                                      ? Colors.white.withOpacity(0.06)
                                      : Colors.white),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.teal
                                : (isDark
                                    ? Colors.white12
                                    : const Color(0xFFCBD5E1)),
                            width: isSelected ? 1.6 : 1.0,
                          ),
                        ),
                        child: Text(
                          _formatSlot(slot.start, isAr),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: !available
                                ? (isDark ? Colors.white24 : Colors.black26)
                                : isSelected
                                    ? Colors.white
                                    : text,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),

              const SizedBox(height: 28),

              // Action buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(isAr ? 'إلغاء' : 'Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.teal,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: _selectedSlot != null && !_submitting
                          ? _submitReschedule
                          : null,
                      child: _submitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              isAr
                                  ? 'تأكيد الموعد الجديد'
                                  : 'Confirm New Time',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime d, bool isAr) {
    return DateFormat('EEEE d MMMM', isAr ? 'ar' : 'en').format(d);
  }

  String _formatSlot(String slot, bool isAr) {
    final parts = slot.split(':');
    if (parts.length < 2) return slot;
    final h = int.tryParse(parts[0]) ?? 0;
    final m = int.tryParse(parts[1]) ?? 0;
    final period = h >= 12 ? (isAr ? 'م' : 'PM') : (isAr ? 'ص' : 'AM');
    final displayH = h == 0 ? 12 : (h > 12 ? h - 12 : h);
    final displayM = m.toString().padLeft(2, '0');
    return '$displayH:$displayM $period';
  }
}
