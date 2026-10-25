import 'package:intl/intl.dart';

import '../models/notification_model.dart';

/// Server notifications are stored as stable English templates plus a payload.
/// The client renders a localized copy so the same notification follows the
/// user's current language (Arabic by default) instead of leaking English.
class LocalizedNotification {
  final String title;
  final String body;

  const LocalizedNotification({required this.title, required this.body});
}

class NotificationLocalizer {
  const NotificationLocalizer._();

  static LocalizedNotification localize(
    InAppNotification notification, {
    required bool isArabic,
  }) {
    if (!isArabic) {
      return LocalizedNotification(
        title: notification.title,
        body: notification.body,
      );
    }

    final payload = notification.payload ?? const <String, dynamic>{};
    final type = notification.typeKey;
    final doctor = _doctor(payload['doctor'] ?? payload['doctor_name']);
    final date = _date(payload['date'] ?? payload['appointment_date']);
    final start = _time(payload['start'] ?? payload['start_time']);
    final department = _text(payload['department']) ?? '';
    final location = _text(payload['location'] ?? payload['clinic']) ?? '';
    final ticket = _text(payload['ticket_number']) ?? '';

    switch (type) {
      case 'appointment.created':
        return LocalizedNotification(
          title: 'تم حجز الموعد',
          body: _join([
            'تم تأكيد موعدك مع $doctor',
            if (date.isNotEmpty) 'يوم $date',
            if (start.isNotEmpty) 'الساعة $start',
            'وتم إصدار تذكرة الدور.',
          ]),
        );
      case 'appointment.confirmed':
        return LocalizedNotification(
          title: 'تم تأكيد الموعد',
          body: _join([
            'موعدك مع $doctor مؤكد',
            if (date.isNotEmpty) 'يوم $date',
            if (start.isNotEmpty) 'الساعة $start',
            '.',
          ]),
        );
      case 'appointment.cancelled':
        return LocalizedNotification(
          title: 'تم إلغاء الموعد',
          body: _join([
            'تم إلغاء موعدك مع $doctor',
            if (date.isNotEmpty) 'يوم $date',
            if (start.isNotEmpty) 'الساعة $start',
            '.',
          ]),
        );
      case 'appointment.rescheduled':
        return LocalizedNotification(
          title: 'تمت إعادة جدولة الموعد',
          body: _join([
            'تم نقل موعدك مع $doctor',
            if (date.isNotEmpty) 'إلى $date',
            if (start.isNotEmpty) 'الساعة $start',
            '.',
          ]),
        );
      case 'appointment.reminder':
        return LocalizedNotification(
          title: 'تذكير بموعدك',
          body: _join([
            'تذكير: لديك موعد مع $doctor غدًا',
            if (start.isNotEmpty) 'الساعة $start',
            '.',
          ]),
        );
      case 'appointment.refunded':
        final refunded = _text(payload['amount']) ?? '';
        final method = (_text(payload['refund_method']) ?? '').toLowerCase();
        final pending = payload['refund_pending'] == true;
        if (pending) {
          return const LocalizedNotification(
            title: 'تم إلغاء الموعد',
            body:
                'تم إلغاء الموعد، واسترداد المبلغ إلى بطاقتك قيد التنفيذ لدى Stripe وقد يستغرق عدة أيام عمل.',
          );
        }
        return LocalizedNotification(
          title: 'تم استرداد قيمة الموعد',
          body: refunded.isEmpty || refunded == '0'
              ? 'تم إلغاء الموعد، ولم يكن هناك مبلغ مدفوع لاسترداده.'
              : method == 'card'
              ? 'تم إرجاع $refunded جنيه إلى بطاقتك وإلغاء الموعد.'
              : 'تم إرجاع $refunded جنيه إلى محفظتك وإلغاء الموعد.',
        );
      case 'appointment.payment_received':
        final paid = _text(payload['amount']) ?? '';
        final paymentMethod = (_text(payload['method']) ?? '').toUpperCase();
        return LocalizedNotification(
          title: 'تم استلام دفع الموعد',
          body: paid.isEmpty
              ? 'تم تسجيل دفع قيمة الموعد.'
              : paymentMethod == 'ONLINE'
              ? 'تم تأكيد دفع $paid جنيه أونلاين لموعدك.'
              : 'تم استلام $paid جنيه لموعدك عند الاستقبال.',
        );
      case 'queue.ready':
        return LocalizedNotification(
          title: 'دورك يقترب',
          body: _join([
            'أنت التالي في طابور ${department.isEmpty ? 'العيادة' : department}.',
            if (location.isNotEmpty) 'توجّه إلى $location.',
            'يرجى البقاء بالقرب من العيادة.',
          ]),
        );
      case 'queue.activated':
        return LocalizedNotification(
          title: 'تذكرتك أصبحت نشطة',
          body: _join([
            if (ticket.isNotEmpty) 'تذكرة رقم $ticket أصبحت نشطة.' else 'تذكرتك أصبحت نشطة.',
            'يرجى البقاء بالقرب من العيادة.',
          ]),
        );
      case 'queue.called':
        return LocalizedNotification(
          title: 'حان دورك الآن',
          body: _join([
            if (ticket.isNotEmpty) 'تذكرة رقم $ticket:' else '',
            'توجّه الآن إلى ${location.isEmpty ? (department.isEmpty ? 'العيادة' : department) : location}.',
            'الطبيب في انتظارك.',
          ]),
        );
      case 'journey.vitals':
        final bp = _bloodPressure(payload);
        return LocalizedNotification(
          title: 'تم تسجيل العلامات الحيوية',
          body: _join([
            bp.isEmpty ? 'تم تسجيل علاماتك الحيوية.' : 'تم تسجيل ضغط الدم: $bp.',
            'يمكنك الآن التوجه إلى الطبيب.',
          ]),
        );
      case 'journey.updated':
        final eventType = (_text(payload['event_type']) ?? '').toUpperCase();
        final note = _text(payload['note']) ?? '';
        final label = _journeyLabel(eventType);
        return LocalizedNotification(
          title: label,
          body: note.isNotEmpty
              ? note
              : _join([
                  'تم تحديث حالة رحلتك داخل المستشفى.',
                  if (location.isNotEmpty) 'الموقع الحالي: $location.',
                ]),
        );
      case 'consultation.requested':
        return LocalizedNotification(
          title: 'استشارة مدفوعة جديدة',
          body: 'بدأ ${_text(payload['patient']) ?? 'المريض'} استشارة أونلاين مدفوعة.',
        );
      case 'consultation.message':
        final sender = (_text(payload['sender_role']) ?? '').toUpperCase();
        final preview = _text(payload['preview']);
        return LocalizedNotification(
          title: sender == 'DOCTOR'
              ? 'رسالة جديدة من الطبيب'
              : 'رسالة استشارة جديدة',
          body: preview ?? 'وصلتك رسالة جديدة في الاستشارة.',
        );
      case 'consultation.ended':
        final endedBy = (_text(payload['ended_by']) ?? '').toUpperCase();
        return LocalizedNotification(
          title: 'انتهت الاستشارة',
          body: endedBy == 'DOCTOR'
              ? 'أنهى الطبيب الاستشارة. يمكنك مراجعة المحادثة أو حجز استشارة جديدة.'
              : 'تم إنهاء الاستشارة بنجاح. يمكنك مراجعة المحادثة أو حجز استشارة جديدة.',
        );
      case 'wallet.topup':
        final amount = _text(payload['amount']);
        return LocalizedNotification(
          title: 'تم شحن المحفظة',
          body: 'تمت إضافة $amount جنيه إلى محفظتك.',
        );
      case 'rating.received':
        return LocalizedNotification(
          title: 'تقييم جديد',
          body: 'شكرًا لمشاركتك تقييم الزيارة.',
        );
      default:
        return _fallbackArabic(notification, doctor, date, start);
    }
  }

  static LocalizedNotification _fallbackArabic(
    InAppNotification notification,
    String doctor,
    String date,
    String start,
  ) {
    final title = notification.title.toLowerCase();
    if (title.contains('appointment') || title.contains('booking')) {
      return LocalizedNotification(
        title: 'تحديث الموعد',
        body: _join([
          'تم تحديث موعدك مع $doctor',
          if (date.isNotEmpty) 'يوم $date',
          if (start.isNotEmpty) 'الساعة $start',
          '.',
        ]),
      );
    }
    if (title.contains('queue') || title.contains('turn')) {
      return const LocalizedNotification(
        title: 'تحديث الدور',
        body: 'تم تحديث حالة دورك في الطابور.',
      );
    }
    // Never leave an English body in the Arabic UI when a localized mapping is
    // missing: show the type-agnostic Arabic fallback instead.
    return LocalizedNotification(
      title: _arabicGenericTitle(notification.type),
      body: 'لديك تحديث جديد من PulseOps. افتح مركز الإشعارات للتفاصيل.',
    );
  }

  static String _arabicGenericTitle(NotificationType type) {
    switch (type) {
      case NotificationType.turn:
        return 'تحديث الدور';
      case NotificationType.approaching:
        return 'موعدك يقترب';
      case NotificationType.bookingConfirmed:
        return 'تحديث الموعد';
      case NotificationType.delay:
        return 'تنبيه تشغيلي';
      case NotificationType.info:
        return 'إشعار جديد';
    }
  }

  static String _journeyLabel(String eventType) {
    switch (eventType) {
      case 'CHECK_IN':
        return 'تم تسجيل حضورك';
      case 'VITALS':
      case 'VITALS_RECORDED':
        return 'تم تسجيل العلامات الحيوية';
      case 'QUEUE':
      case 'QUEUE_ARRIVAL':
        return 'أنت في الطابور';
      case 'CONSULTATION_START':
        return 'بدأت الاستشارة';
      case 'CONSULTATION_END':
        return 'انتهت الاستشارة';
      case 'TRANSFER':
        return 'تم نقلك إلى قسم آخر';
      case 'LEFT_CLINIC':
        return 'تم تسجيل مغادرتك للعيادة';
      case 'PHARMACY':
        return 'توجهت إلى الصيدلية';
      case 'LAB':
        return 'توجهت إلى المعمل';
      case 'BOOKED':
        return 'تم حجز الموعد';
      case 'CANCELLED':
        return 'تم إلغاء الموعد';
      case 'NO_SHOW':
        return 'تم تسجيل عدم الحضور';
      default:
        return 'تحديث رحلة الزيارة';
    }
  }

  static String? _text(dynamic value) {
    final text = value?.toString().trim();
    return text == null || text.isEmpty ? null : text;
  }

  static String _doctor(dynamic value) {
    final name = _text(value);
    if (name == null) return 'الطبيب';
    if (name.startsWith('د.') || name.startsWith('د ')) return name;
    return 'د. $name';
  }

  static String _date(dynamic value) {
    final raw = _text(value);
    if (raw == null) return '';
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return raw;
    try {
      return DateFormat('d MMMM yyyy', 'ar').format(parsed);
    } catch (_) {
      return DateFormat('yyyy/MM/dd').format(parsed);
    }
  }

  static String _time(dynamic value) {
    final raw = _text(value);
    if (raw == null) return '';
    if (raw.length >= 5) return raw.substring(0, 5);
    return raw;
  }

  static String _bloodPressure(Map<String, dynamic> payload) {
    final sys = _text(payload['systolic']);
    final dia = _text(payload['diastolic']);
    if (sys == null || dia == null) return '';
    return '$sys/$dia';
  }

  static String _join(Iterable<String> parts) {
    final cleaned = parts
        .where((part) => part.trim().isNotEmpty)
        .map((part) => part.trim())
        .toList();
    final buffer = StringBuffer();
    for (final part in cleaned) {
      if (buffer.isEmpty) {
        buffer.write(part);
      } else if (part == '.' || part == '،' || part == ':') {
        buffer.write(part);
      } else {
        buffer.write(' $part');
      }
    }
    return buffer.toString();
  }
}
