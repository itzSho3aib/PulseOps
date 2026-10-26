import { ApiError } from '@/api/client';

export const ERROR_MESSAGES_AR: Record<string, string> = {
  IN_PAST: 'لا يمكن حجز موعد في وقت ماضٍ. يرجى اختيار موعد قادم.',
  SLOT_TAKEN: 'تم حجز هذا الموعد للتو بواسطة مريض آخر. يرجى اختيار موعد آخر.',
  OUTSIDE_SCHEDULE: 'الوقت المحدد خارج أوقات العمل الرسمية للطبيب أو في يوم عطلة.',
  IN_BREAK: 'الوقت المحدد يتزامن مع فترة استراحة الطبيب.',
  DAILY_LIMIT: 'اكتمل الحد الأقصى للمواعيد المتاحة لهذا الطبيب في هذا اليوم.',
  SLOT_INVALID: 'الموعد المحدد غير صالح أو غير متاح.',
  CANNOT_CANCEL: 'لا يمكن إلغاء هذا الموعد.',
  CANNOT_RESCHEDULE: 'لا يمكن إعادة جدولة هذا الموعد.',
  NOT_FOUND: 'العنصر المطلوب غير موجود أو تم حذفه.',
  FORBIDDEN: 'ليس لديك صلاحية لإجراء هذه العملية.',
  UNAUTHENTICATED: 'يرجى تسجيل الدخول للمتابعة.',
  VALIDATION_ERROR: 'بيانات غير صحيحة، يرجى مراجعة الحقول المدخلة.',
  INTERNAL_ERROR: 'حدث خطأ في الخادم، يرجى المحاولة مرة أخرى لاحقاً.',
};

export const ERROR_MESSAGES_EN: Record<string, string> = {
  IN_PAST: 'Cannot book an appointment in the past. Please select an upcoming slot.',
  SLOT_TAKEN: 'This slot was just taken. Please choose another time.',
  OUTSIDE_SCHEDULE: 'Appointment time is outside the doctor’s scheduled hours or on a day off.',
  IN_BREAK: 'This time overlaps the doctor’s break.',
  DAILY_LIMIT: 'The doctor’s daily appointment limit has been reached for this date.',
  SLOT_INVALID: 'The selected slot is invalid or unavailable.',
  CANNOT_CANCEL: 'Cannot cancel this appointment.',
  CANNOT_RESCHEDULE: 'Cannot reschedule this appointment.',
  NOT_FOUND: 'The requested resource was not found.',
  FORBIDDEN: 'You do not have permission to perform this action.',
  UNAUTHENTICATED: 'Please log in to continue.',
  VALIDATION_ERROR: 'Invalid input. Please check the entered fields.',
  INTERNAL_ERROR: 'A server error occurred. Please try again later.',
};

const SPECIFIC_MESSAGE_TRANSLATIONS: Record<string, string> = {
  'This appointment time has passed. Please contact reception.': 'انتهى وقت هذا الموعد، يرجى مراجعة موظف الاستقبال.',
  'Cannot check in for a past appointment.': 'لا يمكن تسجيل الحضور لموعد في تاريخ سابق.',
  'Check-in is only available within 48 hours of the appointment.': 'تسجيل الحضور متاح فقط خلال 48 ساعة قبل الموعد أو في يومه.',
  'Check-in is only possible on the day of the appointment.': 'تسجيل الحضور متاح فقط في يوم الموعد.',
  'Invalid email or password.': 'البريد الإلكتروني أو كلمة المرور غير صحيحة.',
  'This account has been deactivated.': 'هذا الحساب تم تعطيله.',
  'You are not a member of this hospital.': 'ليس لديك صلاحية وصول لهذه المستشفى.',
  'Cannot check in an appointment in status CANCELLED.': 'لا يمكن تسجيل الحضور لموعد ملغى.',
  'Cannot check in an appointment in status COMPLETED.': 'تم الانتهاء من هذا الموعد بالفعل.',
  'Cannot check in an appointment in status ARRIVED.': 'تم تسجيل حضورك بالفعل لهذا الموعد.',
  'This email is not registered with us. Please check the email address linked to your account.': 'هذا البريد الإلكتروني غير مسجل لدينا. اتأكد من البريد الإلكتروني المربوط بمنصتنا.',
  'An account with this email already exists.': 'هذا البريد الإلكتروني مسجل بالفعل. يمكنك تسجيل الدخول بدلاً من ذلك.',
  'Password must be at least 8 characters and contain lowercase, uppercase and digits.': 'يجب أن تتكون كلمة المرور من 8 أحرف على الأقل وتحتوي على حرف كبير وحرف صغير ورقم.',
  'Password must be at least 8 characters with lowercase, uppercase and digits.': 'يجب أن تتكون كلمة المرور من 8 أحرف على الأقل وتحتوي على حرف كبير وحرف صغير ورقم.',
  'This link is invalid or has expired.': 'كود التحقق غير صحيح أو انتهت صلاحيته. يُرجى طلب كود جديد.',
};

export function getFriendlyErrorMessage(err: unknown, lang: 'ar' | 'en' = 'ar'): string {
  if (err instanceof ApiError) {
    if (err.message && SPECIFIC_MESSAGE_TRANSLATIONS[err.message]) {
      return lang === 'ar' ? SPECIFIC_MESSAGE_TRANSLATIONS[err.message] : err.message;
    }
    const dict = lang === 'ar' ? ERROR_MESSAGES_AR : ERROR_MESSAGES_EN;
    if (err.code && err.code !== 'VALIDATION_ERROR' && dict[err.code]) {
      return dict[err.code];
    }
    if (err.message) {
      return err.message;
    }
    if (dict[err.code]) {
      return dict[err.code];
    }
  }
  if (err instanceof Error) {
    if (SPECIFIC_MESSAGE_TRANSLATIONS[err.message]) {
      return lang === 'ar' ? SPECIFIC_MESSAGE_TRANSLATIONS[err.message] : err.message;
    }
    for (const code of Object.keys(ERROR_MESSAGES_AR)) {
      if (err.message.includes(code)) {
        return lang === 'ar' ? ERROR_MESSAGES_AR[code] : ERROR_MESSAGES_EN[code];
      }
    }
    return err.message;
  }
  return lang === 'ar' ? 'حدث خطأ غير متوقع. يرجى المحاولة مرة أخرى.' : 'An unexpected error occurred. Please try again.';
}
