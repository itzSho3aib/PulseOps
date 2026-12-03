import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/utils/currency.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/pulse_badge.dart';
import '../../../core/widgets/pulse_liquid_glass.dart';
import '../../auth/providers/auth_provider.dart';
import '../../engagement/models/engagement_models.dart';
import '../../engagement/providers/engagement_providers.dart';
import '../../engagement/widgets/vitals_dialog.dart';
import '../providers/doctor_queue_provider.dart';

class DoctorConsoleScreen extends ConsumerWidget {
  const DoctorConsoleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAr = ref.watch(isArabicProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final state = ref.watch(doctorQueueProvider);
    final consultationsAsync = ref.watch(consultationsProvider);
    final activeConsultations =
        (consultationsAsync.valueOrNull ?? const <ConsultationSession>[])
            .where((session) => session.isActive)
            .toList();
    final auth = ref.watch(authProvider);
    final doctorName = auth.user?.name ?? '';
    final current = state.currentPatient;
    final muted = isDark
        ? AppColors.textDarkSecondary
        : AppColors.textLightSecondary;
    final text = isDark
        ? AppColors.textDarkPrimary
        : AppColors.textLightPrimary;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: LiquidGlassBackground(
        child: RefreshIndicator(
          onRefresh: () async {
            await ref.read(doctorQueueProvider.notifier).refresh();
            ref.invalidate(consultationsProvider);
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.symmetric(
              horizontal: context.isMobile ? 16 : 24,
              vertical: context.isMobile ? 18 : 24,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _header(context, isAr, doctorName, state, muted, text, ref),
                const SizedBox(height: 18),
                if (state.error != null) ...[
                  _errorBanner(isAr, state.error!, ref),
                  const SizedBox(height: 14),
                ],
                _kpis(isAr, state, activeConsultations.length),
                const SizedBox(height: 16),
                _onlineConsultationsPanel(
                  context,
                  isAr,
                  consultationsAsync,
                  muted,
                  text,
                ),
                const SizedBox(height: 18),
                if (current != null) ...[
                  _vitalsStrip(context, ref, isAr, current, muted, text),
                  const SizedBox(height: 16),
                ],
                if (state.isLoading && state.lastUpdated == null)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 60),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (context.isDesktop)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 5,
                        child: _currentPatientCard(
                          context,
                          ref,
                          isAr,
                          current,
                          muted,
                          text,
                        ),
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        flex: 6,
                        child: _waitingList(
                          context,
                          ref,
                          isAr,
                          state,
                          muted,
                          text,
                        ),
                      ),
                    ],
                  )
                else ...[
                  _currentPatientCard(context, ref, isAr, current, muted, text),
                  const SizedBox(height: 16),
                  _waitingList(context, ref, isAr, state, muted, text),
                ],
                const SizedBox(height: 18),
                _completedList(isAr, state, muted, text),
                const SizedBox(height: 18),
                if (context.isDesktop)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _feeCard(context, ref, isAr, muted, text)),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _affiliationsCard(context, ref, isAr, muted, text),
                      ),
                    ],
                  )
                else ...[
                  _feeCard(context, ref, isAr, muted, text),
                  const SizedBox(height: 14),
                  _affiliationsCard(context, ref, isAr, muted, text),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(
    BuildContext context,
    bool isAr,
    String doctorName,
    DoctorQueueState state,
    Color muted,
    Color text,
    WidgetRef ref,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isAr ? 'عيادة الطبيب' : 'Doctor clinic',
                style: TextStyle(
                  fontSize: context.isMobile ? 22 : 28,
                  fontWeight: FontWeight.w700,
                  color: text,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                isAr
                    ? '${doctorName.isEmpty ? 'الطبيب' : doctorName} — قائمة مرضاك من /queues مباشرة.'
                    : '${doctorName.isEmpty ? 'Doctor' : doctorName} — your patients directly from /queues.',
                style: TextStyle(fontSize: 12.5, color: muted),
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
                  if (state.lastUpdated != null)
                    PulseBadge(
                      label: isAr
                          ? 'آخر تحديث ${DateFormat('HH:mm:ss').format(state.lastUpdated!)}'
                          : 'Updated ${DateFormat('HH:mm:ss').format(state.lastUpdated!)}',
                      variant: PulseBadgeVariant.neutral,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => context.push('/appointments'),
                    icon: const Icon(LucideIcons.calendarClock, size: 15),
                    label: Text(
                      isAr ? 'مواعيدي' : 'My schedule',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () => context.push('/consultations'),
                    icon: const Icon(LucideIcons.messagesSquare, size: 15),
                    label: Text(
                      isAr ? 'المحادثات المدفوعة' : 'Paid chats',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        IconButton.filledTonal(
          tooltip: isAr ? 'تحديث القائمة' : 'Refresh queue',
          onPressed: state.isLoading
              ? null
              : () => ref.read(doctorQueueProvider.notifier).refresh(),
          icon: state.isLoading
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

  Widget _kpis(bool isAr, DoctorQueueState state, int activeChats) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        _kpi(
          isAr ? 'في الانتظار' : 'Waiting',
          '${state.waitingQueue.length}',
          AppColors.amber,
          LucideIcons.hourglass,
        ),
        _kpi(
          isAr ? 'المريض الحالي' : 'Current patient',
          state.currentPatient == null ? '0' : '1',
          AppColors.emerald,
          LucideIcons.stethoscope,
        ),
        _kpi(
          isAr ? 'مكتمل اليوم' : 'Completed today',
          '${state.completedToday.length}',
          AppColors.electricCyan,
          LucideIcons.checkCircle2,
        ),
        _kpi(
          isAr ? 'محادثات نشطة' : 'Active chats',
          '$activeChats',
          AppColors.pulseTeal,
          LucideIcons.messagesSquare,
        ),
      ],
    );
  }

  Widget _onlineConsultationsPanel(
    BuildContext context,
    bool isAr,
    AsyncValue<List<ConsultationSession>> async,
    Color muted,
    Color text,
  ) {
    return PulseLiquidGlass(
      level: GlassLevel.subtle,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                LucideIcons.messagesSquare,
                size: 17,
                color: AppColors.electricCyan,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isAr ? 'الاستشارات الأونلاين المدفوعة' : 'Paid online consultations',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: text,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => context.push('/consultations'),
                child: Text(
                  isAr ? 'عرض الكل' : 'View all',
                  style: const TextStyle(fontSize: 11),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          async.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: LinearProgressIndicator(minHeight: 2),
            ),
            error: (_, _) => Row(
              children: [
                Expanded(
                  child: Text(
                    isAr
                        ? 'تعذر تحميل المحادثات المدفوعة.'
                        : 'Unable to load paid chats.',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.error,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => context.push('/consultations'),
                  child: Text(isAr ? 'فتح' : 'Open'),
                ),
              ],
            ),
            data: (sessions) {
              final active = sessions
                  .where((session) => session.isActive)
                  .toList();
              if (active.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(
                    isAr
                        ? 'لا توجد استشارات نشطة الآن. ستظهر هنا فور حجز المريض ودفع الرسوم.'
                        : 'No active chats right now. New paid consultations appear here as soon as a patient books.',
                    style: TextStyle(fontSize: 11.5, color: muted, height: 1.5),
                  ),
                );
              }
              return Column(
                children: active.take(3).map((session) {
                  final patient = session.patientName.trim().isEmpty
                      ? (isAr ? 'المريض' : 'Patient')
                      : session.patientName;
                  final last = session.lastMessageAt;
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.electricCyan.withAlpha(18),
                            border: Border.all(
                              color: AppColors.electricCyan.withAlpha(55),
                            ),
                          ),
                          child: Text(
                            patient.substring(0, 1).toUpperCase(),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.electricCyan,
                            ),
                          ),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                patient,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: text,
                                ),
                              ),
                              Text(
                                last == null
                                    ? (isAr ? 'بانتظار أول رسالة' : 'Awaiting first message')
                                    : (isAr
                                          ? 'آخر رسالة ${DateFormat('HH:mm').format(last.toLocal())}'
                                          : 'Last message ${DateFormat('HH:mm').format(last.toLocal())}'),
                                style: TextStyle(fontSize: 10, color: muted),
                              ),
                            ],
                          ),
                        ),
                        FilledButton.tonal(
                          onPressed: () =>
                              context.push('/consultations/${session.id}'),
                          child: Text(
                            isAr ? 'فتح' : 'Open',
                            style: const TextStyle(fontSize: 10.5),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              );
            },
          ),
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

  Widget _vitalsStrip(
    BuildContext context,
    WidgetRef ref,
    bool isAr,
    DoctorQueueItem current,
    Color muted,
    Color text,
  ) {
    final appointmentId = current.appointmentId;
    return PulseLiquidGlass(
      level: GlassLevel.subtle,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                LucideIcons.heartPulse,
                size: 17,
                color: AppColors.pulseTeal,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isAr ? 'العلامات الحيوية قبل الكشف' : 'Pre-consultation vitals',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: text,
                  ),
                ),
              ),
              if (appointmentId != null && appointmentId.isNotEmpty)
                TextButton.icon(
                  onPressed: () => _recordVitals(
                    context,
                    ref,
                    isAr,
                    current,
                  ),
                  icon: const Icon(LucideIcons.plus, size: 14),
                  label: Text(
                    isAr ? 'تسجيل' : 'Record',
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (appointmentId == null || appointmentId.isEmpty)
            Text(
              isAr
                  ? 'لا يوجد موعد مرتبط بهذه التذكرة، لذلك لا تتوفر علامات حيوية.'
                  : 'No appointment is linked to this ticket, so vitals are unavailable.',
              style: TextStyle(fontSize: 11.5, color: muted),
            )
          else
            ref.watch(vitalsProvider(appointmentId)).when(
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: LinearProgressIndicator(minHeight: 2),
                  ),
                  error: (_, _) => Text(
                    isAr ? 'تعذر تحميل العلامات الحيوية.' : 'Unable to load vitals.',
                    style: const TextStyle(color: AppColors.error, fontSize: 11.5),
                  ),
                  data: (vitals) {
                    if (vitals.isEmpty) {
                      return Text(
                        isAr
                            ? 'لم تُسجل العلامات الحيوية بعد. سجّلها الآن قبل بدء الكشف.'
                            : 'Vitals are not recorded yet. Record them before the consultation.',
                        style: TextStyle(fontSize: 11.5, color: muted),
                      );
                    }
                    final latest = vitals.first;
                    final items = <_VitalChip>[
                      _VitalChip(
                        isAr ? 'الضغط' : 'BP',
                        latest.bloodPressure,
                        AppColors.pulseTeal,
                      ),
                      if (latest.pulse != null)
                        _VitalChip(
                          isAr ? 'النبض' : 'Pulse',
                          latest.pulse!.toStringAsFixed(0),
                          AppColors.pulseBlue,
                        ),
                      if (latest.temperatureC != null)
                        _VitalChip(
                          isAr ? 'الحرارة' : 'Temp',
                          '${latest.temperatureC!.toStringAsFixed(1)}°C',
                          AppColors.amber,
                        ),
                      if (latest.spo2 != null)
                        _VitalChip(
                          isAr ? 'الأكسجين' : 'SpO₂',
                          '${latest.spo2}%',
                          AppColors.aqua,
                        ),
                      if (latest.weightKg != null)
                        _VitalChip(
                          isAr ? 'الوزن' : 'Weight',
                          '${latest.weightKg!.toStringAsFixed(0)} kg',
                          AppColors.purple,
                        ),
                      if (latest.heightCm != null)
                        _VitalChip(
                          isAr ? 'الطول' : 'Height',
                          '${latest.heightCm} cm',
                          AppColors.emerald,
                        ),
                    ];
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: items
                              .map(
                                (item) => Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 11,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: item.color.withAlpha(20),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: item.color.withAlpha(50),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        '${item.label} ',
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: muted,
                                        ),
                                      ),
                                      Text(
                                        item.value,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: item.color,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          isAr
                              ? 'آخر تسجيل: ${latest.recordedAt == null ? '—' : DateFormat('d MMM • hh:mm a').format(latest.recordedAt!)}${(latest.notes ?? '').isEmpty ? '' : ' • ${latest.notes}'}'
                              : 'Last recorded: ${latest.recordedAt == null ? '—' : DateFormat('d MMM • hh:mm a').format(latest.recordedAt!)}${(latest.notes ?? '').isEmpty ? '' : ' • ${latest.notes}'}',
                          style: TextStyle(fontSize: 10, color: muted),
                        ),
                      ],
                    );
                  },
                ),
        ],
      ),
    );
  }

  Future<void> _recordVitals(
    BuildContext context,
    WidgetRef ref,
    bool isAr,
    DoctorQueueItem current,
  ) async {
    final appointmentId = current.appointmentId;
    if (appointmentId == null || appointmentId.isEmpty) return;
    final saved = await showVitalsDialog(
      context,
      ref,
      appointmentId: appointmentId,
      patientName: current.patientName,
    );
    if (!saved || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isAr ? 'تم حفظ العلامات الحيوية.' : 'Vitals saved.',
        ),
        backgroundColor: AppColors.emerald,
      ),
    );
  }

  Widget _feeCard(
    BuildContext context,
    WidgetRef ref,
    bool isAr,
    Color muted,
    Color text,
  ) {
    final profile = ref.watch(doctorProfileProvider);
    return PulseLiquidGlass(
      level: GlassLevel.subtle,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(LucideIcons.badgeDollarSign, size: 17, color: AppColors.navy),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isAr ? 'رسوم العيادة والاستشارة' : 'Clinic & consultation fees',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: text,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => _editFees(context, ref, isAr),
                child: Text(isAr ? 'تعديل' : 'Edit', style: const TextStyle(fontSize: 11)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          profile.when(
            loading: () => const LinearProgressIndicator(minHeight: 2),
            error: (_, _) => Text(
              isAr ? 'تعذر تحميل رسوم العيادة.' : 'Unable to load fees.',
              style: const TextStyle(color: AppColors.error, fontSize: 11),
            ),
            data: (data) {
              if (data == null) {
                return Text(
                  isAr ? 'لا يوجد ملف رسوم مرتبط بحسابك.' : 'No fee profile is linked to your account.',
                  style: TextStyle(fontSize: 11, color: muted),
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _feeRow(
                    isAr ? 'رسوم الكشف' : 'Consultation fee',
                    '${data.consultationFee.toStringAsFixed(0)} ${currencyLabel(data.currency, isAr)}',
                    text,
                    muted,
                  ),
                  _feeRow(
                    isAr ? 'رسوم الاستشارة الأونلاين' : 'Online chat fee',
                    '${data.chatFee.toStringAsFixed(0)} ${currencyLabel(data.currency, isAr)}',
                    text,
                    muted,
                  ),
                  _feeRow(
                    isAr ? 'المحادثة المدفوعة' : 'Paid chat',
                    data.chatEnabled
                        ? (isAr ? 'مُفعّلة' : 'Enabled')
                        : (isAr ? 'متوقفة' : 'Disabled'),
                    text,
                    muted,
                  ),
                  _feeRow(
                    isAr ? 'تقييم المرضى' : 'Patient rating',
                    data.reviewsCount == 0
                        ? '—'
                        : '${data.rating.toStringAsFixed(1)} / 5 (${data.reviewsCount})',
                    text,
                    muted,
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _feeRow(String label, String value, Color text, Color muted) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(fontSize: 11, color: muted),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: text,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _editFees(
    BuildContext context,
    WidgetRef ref,
    bool isAr,
  ) async {
    final profile = ref.read(doctorProfileProvider).valueOrNull;
    final fee = TextEditingController(
      text: profile == null ? '' : profile.consultationFee.toStringAsFixed(0),
    );
    final chatFee = TextEditingController(
      text: profile == null ? '' : profile.chatFee.toStringAsFixed(0),
    );
    var chatEnabled = profile?.chatEnabled ?? true;
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            isAr ? 'تعديل رسوم العيادة' : 'Edit clinic fees',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          content: SizedBox(
            width: 380,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: fee,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: isAr ? 'رسوم الكشف (جنيه)' : 'Consultation fee (EGP)',
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: chatFee,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: isAr ? 'رسوم الاستشارة الأونلاين (جنيه)' : 'Online chat fee (EGP)',
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 6),
                  SwitchListTile(
                    value: chatEnabled,
                    contentPadding: EdgeInsets.zero,
                    onChanged: (value) => setDialogState(() => chatEnabled = value),
                    title: Text(
                      isAr ? 'السماح بالمحادثات المدفوعة' : 'Allow paid chats',
                      style: const TextStyle(fontSize: 12),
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
              child: Text(isAr ? 'حفظ' : 'Save'),
            ),
          ],
        ),
      ),
    );
    if (saved != true) {
      fee.dispose();
      chatFee.dispose();
      return;
    }
    try {
      await ref.read(engagementApiProvider).updateDoctorProfile(
            consultationFeeCents: (double.tryParse(fee.text.trim()) ?? 0) == 0
                ? null
                : ((double.tryParse(fee.text.trim()) ?? 0) * 100).round(),
            chatFeeCents: (double.tryParse(chatFee.text.trim()) ?? 0) == 0
                ? null
                : ((double.tryParse(chatFee.text.trim()) ?? 0) * 100).round(),
            chatEnabled: chatEnabled,
          );
      ref.invalidate(doctorProfileProvider);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isAr ? 'تم تحديث الرسوم.' : 'Fees updated.'),
          backgroundColor: AppColors.emerald,
        ),
      );
    } on EngagementException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    } finally {
      fee.dispose();
      chatFee.dispose();
    }
  }

  Widget _affiliationsCard(
    BuildContext context,
    WidgetRef ref,
    bool isAr,
    Color muted,
    Color text,
  ) {
    final affiliations = ref.watch(affiliationsProvider);
    return PulseLiquidGlass(
      level: GlassLevel.subtle,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(LucideIcons.building2, size: 17, color: AppColors.aqua),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isAr ? 'المستشفيات المرتبطة' : 'Hospital affiliations',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: text,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          affiliations.when(
            loading: () => const LinearProgressIndicator(minHeight: 2),
            error: (_, _) => Text(
              isAr ? 'تعذر تحميل المستشفيات.' : 'Unable to load affiliations.',
              style: const TextStyle(color: AppColors.error, fontSize: 11),
            ),
            data: (items) {
              if (items.isEmpty) {
                return Text(
                  isAr ? 'لا توجد ارتباطات أخرى.' : 'No other affiliations.',
                  style: TextStyle(fontSize: 11, color: muted),
                );
              }
              return Column(
                children: items
                    .map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 7),
                        child: Row(
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: item.isCurrent
                                    ? AppColors.emerald
                                    : muted.withAlpha(90),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.hospitalName.isEmpty
                                        ? '—'
                                        : item.hospitalName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: text,
                                    ),
                                  ),
                                  Text(
                                    '${item.city.isEmpty ? '' : '${item.city} • '}${isAr ? 'اليوم' : 'today'} ${item.todayAppointments} • ${isAr ? 'قادم' : 'upcoming'} ${item.upcomingAppointments}',
                                    style: TextStyle(fontSize: 9.5, color: muted),
                                  ),
                                ],
                              ),
                            ),
                            if (!item.isCurrent)
                              TextButton(
                                onPressed: () => _switchHospital(context, ref, isAr, item),
                                child: Text(
                                  isAr ? 'تبديل' : 'Switch',
                                  style: const TextStyle(fontSize: 10.5),
                                ),
                              )
                            else
                              const Icon(
                                LucideIcons.checkCircle2,
                                size: 15,
                                color: AppColors.emerald,
                              ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _switchHospital(
    BuildContext context,
    WidgetRef ref,
    bool isAr,
    DoctorAffiliation item,
  ) async {
    final ok = await ref.read(authProvider.notifier).switchHospital(item.hospitalId);
    if (!ok || !context.mounted) {
      if (context.mounted) {
        final error = ref.read(authProvider).errorMessage;
        if (error != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(error)),
          );
        }
      }
      return;
    }
    ref.invalidate(affiliationsProvider);
    ref.invalidate(doctorProfileProvider);
    ref.invalidate(teamProvider);
    await ref.read(doctorQueueProvider.notifier).refresh();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isAr
              ? 'تم التبديل إلى ${item.hospitalName}.'
              : 'Switched to ${item.hospitalName}.',
        ),
        backgroundColor: AppColors.emerald,
      ),
    );
  }

  Widget _currentPatientCard(
    BuildContext context,
    WidgetRef ref,
    bool isAr,
    DoctorQueueItem? current,
    Color muted,
    Color text,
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
                LucideIcons.userCheck,
                color: AppColors.emerald,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isAr ? 'المريض الحالي' : 'Current patient',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: text,
                  ),
                ),
              ),
              PulseBadge(
                label: current == null
                    ? (isAr ? 'لا يوجد' : 'None')
                    : _statusLabel(current.status, isAr),
                variant: current == null
                    ? PulseBadgeVariant.neutral
                    : PulseBadgeVariant.success,
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (current == null)
            Text(
              isAr
                  ? 'لا يوجد مريض داخل العيادة. نادِ التالي من قائمة الانتظار.'
                  : 'No patient in the clinic. Call the next patient from the waiting list.',
              style: TextStyle(fontSize: 12.5, height: 1.5, color: muted),
            )
          else ...[
            Row(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.emerald.withAlpha(24),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.emerald.withAlpha(70)),
                  ),
                  child: Text(
                    current.ticketNumber,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.emerald,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        current.patientName,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: text,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        isAr
                            ? 'الموعد ${current.appointmentTime} • الانتظار ${current.waitMinutes} دقيقة'
                            : 'Appointment ${current.appointmentTime} • Waited ${current.waitMinutes} min',
                        style: TextStyle(fontSize: 11.5, color: muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (current.status == 'CALLED')
                  FilledButton.icon(
                    onPressed: () =>
                        _run(context, ref, isAr, current.id, 'start'),
                    icon: const Icon(LucideIcons.play, size: 16),
                    label: Text(isAr ? 'ابدأ الخدمة' : 'Start service'),
                  ),
                if (current.status == 'IN_SERVICE')
                  FilledButton.icon(
                    onPressed: () =>
                        _run(context, ref, isAr, current.id, 'complete'),
                    icon: const Icon(LucideIcons.checkCircle2, size: 16),
                    label: Text(isAr ? 'إنهاء الزيارة' : 'Complete visit'),
                  ),
                if (current.appointmentId != null &&
                    current.appointmentId!.isNotEmpty)
                  OutlinedButton.icon(
                    onPressed: () =>
                        _updateJourney(context, ref, isAr, current),
                    icon: const Icon(LucideIcons.mapPin, size: 16),
                    label: Text(
                      isAr ? 'تحديث الموقع / مغادرة' : 'Location / leave',
                    ),
                  ),
                OutlinedButton.icon(
                  onPressed: () => _run(context, ref, isAr, current.id, 'skip'),
                  icon: const Icon(LucideIcons.skipForward, size: 16),
                  label: Text(isAr ? 'تخطّي' : 'Skip'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _updateJourney(
    BuildContext context,
    WidgetRef ref,
    bool isAr,
    DoctorQueueItem current,
  ) async {
    final appointmentId = current.appointmentId;
    if (appointmentId == null || appointmentId.isEmpty) return;
    final location = TextEditingController();
    final note = TextEditingController();
    var eventType = 'TRANSFER';
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            isAr ? 'تحديث رحلة المريض' : 'Update patient journey',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    value: eventType,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: isAr ? 'الحدث' : 'Event',
                      isDense: true,
                    ),
                    items: [
                      DropdownMenuItem(
                        value: 'TRANSFER',
                        child: Text(isAr ? 'نقل لقسم آخر' : 'Transfer department'),
                      ),
                      DropdownMenuItem(
                        value: 'PHARMACY',
                        child: Text(isAr ? 'توجه للصيدلية' : 'To pharmacy'),
                      ),
                      DropdownMenuItem(
                        value: 'LAB',
                        child: Text(isAr ? 'توجه للمعمل' : 'To lab'),
                      ),
                      DropdownMenuItem(
                        value: 'LEFT_CLINIC',
                        child: Text(isAr ? 'غادر العيادة' : 'Left clinic'),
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
                      labelText: isAr ? 'الموقع' : 'Location',
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: note,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: isAr ? 'ملاحظة للمريض' : 'Patient note',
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
              child: Text(isAr ? 'حفظ' : 'Save'),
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
            appointmentId: appointmentId,
            eventType: eventType,
            location: location.text.trim(),
            note: note.text.trim(),
          );
      ref.invalidate(journeyProvider(appointmentId));
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'تم تحديث رحلة المريض.'
                : 'Patient journey updated.',
          ),
          backgroundColor: AppColors.emerald,
        ),
      );
    } on EngagementException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    } finally {
      location.dispose();
      note.dispose();
    }
  }

  Widget _waitingList(
    BuildContext context,
    WidgetRef ref,
    bool isAr,
    DoctorQueueState state,
    Color muted,
    Color text,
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
                LucideIcons.users,
                color: AppColors.electricCyan,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isAr
                      ? 'قائمة الانتظار (${state.waitingQueue.length})'
                      : 'Waiting list (${state.waitingQueue.length})',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: text,
                  ),
                ),
              ),
              if (state.waitingQueue.isNotEmpty)
                FilledButton.icon(
                  onPressed: () async {
                    final error = await ref
                        .read(doctorQueueProvider.notifier)
                        .callNextPatient();
                    if (!context.mounted) return;
                    if (error != null) {
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(SnackBar(content: Text(error)));
                    }
                  },
                  icon: const Icon(LucideIcons.megaphone, size: 15),
                  label: Text(isAr ? 'نادِ التالي' : 'Call next'),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (state.waitingQueue.isEmpty)
            Text(
              isAr ? 'لا يوجد مرضى في الانتظار.' : 'No patients waiting.',
              style: TextStyle(fontSize: 12, color: muted),
            )
          else
            ...state.waitingQueue.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.amber.withAlpha(14),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.amber.withAlpha(45)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.amber.withAlpha(24),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          item.ticketNumber,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.amber,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.patientName,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: text,
                              ),
                            ),
                            Text(
                              isAr
                                  ? 'انتظار ${item.waitMinutes} د • ${item.appointmentTime}'
                                  : 'Wait ${item.waitMinutes} min • ${item.appointmentTime}',
                              style: TextStyle(fontSize: 10.5, color: muted),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () =>
                            _run(context, ref, isAr, item.id, 'call'),
                        child: Text(isAr ? 'نادِ' : 'Call'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _completedList(
    bool isAr,
    DoctorQueueState state,
    Color muted,
    Color text,
  ) {
    if (state.completedToday.isEmpty) return const SizedBox.shrink();
    return PulseLiquidGlass(
      level: GlassLevel.subtle,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isAr
                ? 'مكتمل اليوم (${state.completedToday.length})'
                : 'Completed today (${state.completedToday.length})',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: text,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: state.completedToday
                .map(
                  (item) => Chip(
                    avatar: const Icon(
                      LucideIcons.checkCircle2,
                      size: 15,
                      color: AppColors.success,
                    ),
                    label: Text(
                      '${item.ticketNumber} • ${item.patientName}',
                      style: TextStyle(fontSize: 11, color: muted),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _errorBanner(bool isAr, String error, WidgetRef ref) {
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
            onPressed: () => ref.read(doctorQueueProvider.notifier).refresh(),
            child: Text(isAr ? 'إعادة المحاولة' : 'Retry'),
          ),
        ],
      ),
    );
  }

  Future<void> _run(
    BuildContext context,
    WidgetRef ref,
    bool isAr,
    String entryId,
    String action,
  ) async {
    final error = await ref
        .read(doctorQueueProvider.notifier)
        .performAction(entryId, action);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          error ?? (isAr ? 'تم تحديث حالة المريض.' : 'Patient status updated.'),
        ),
      ),
    );
  }

  String _statusLabel(String status, bool isAr) {
    switch (status) {
      case 'CALLED':
        return isAr ? 'تم النداء' : 'Called';
      case 'IN_SERVICE':
        return isAr ? 'داخل الخدمة' : 'In service';
      default:
        return status;
    }
  }
}

class _VitalChip {
  final String label;
  final String value;
  final Color color;

  const _VitalChip(this.label, this.value, this.color);
}
