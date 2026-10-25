class AppStrings {
  // Navigation & Shell
  static String appName(bool isAr) =>
      isAr ? 'PulseOps للرعاية الذكية' : 'PulseOps Health OS';
  static String home(bool isAr) => isAr ? 'الرئيسية' : 'Dashboard';
  static String appointments(bool isAr) => isAr ? 'المواعيد' : 'Appointments';
  static String bookAppointment(bool isAr) => isAr ? 'حجز موعد' : 'Book Visit';
  static String liveQueue(bool isAr) => isAr ? 'الدور الحي' : 'Live Queue';
  static String aiAssistant(bool isAr) => isAr ? 'المساعد الطبي' : 'AI Medical';
  static String doctorConsole(bool isAr) =>
      isAr ? 'لوحة الطبيب' : 'Doctor Desk';
  static String settings(bool isAr) => isAr ? 'الإعدادات' : 'Settings';
  static String logout(bool isAr) => isAr ? 'تسجيل الخروج' : 'Sign Out';
  static String language(bool isAr) => isAr ? 'اللغة' : 'Language';
  static String themeMode(bool isAr) => isAr ? 'المظهر' : 'Theme';

  // Auth Strings
  static String signIn(bool isAr) => isAr ? 'تسجيل الدخول' : 'Sign In';
  static String signUp(bool isAr) =>
      isAr ? 'إنشاء حساب جديد' : 'Create Account';
  static String welcomeBack(bool isAr) =>
      isAr ? 'مرحباً بعودتك' : 'Welcome Back';
  static String welcomeSubtitle(bool isAr) => isAr
      ? 'سجل دخولك لمتابعة مواعيدك ودورك والفحوصات الطبية.'
      : 'Access your appointments, live queue status and medical care.';
  static String email(bool isAr) =>
      isAr ? 'البريد الإلكتروني' : 'Email Address';
  static String phone(bool isAr) =>
      isAr ? 'رقم الهاتف المحمول' : 'Mobile Phone Number';
  static String emailOrPhone(bool isAr) =>
      isAr ? 'البريد الإلكتروني أو رقم الهاتف' : 'Email or Mobile Number';
  static String password(bool isAr) => isAr ? 'كلمة المرور' : 'Password';
  static String confirmPassword(bool isAr) =>
      isAr ? 'تأكيد كلمة المرور' : 'Confirm Password';
  static String fullName(bool isAr) => isAr ? 'الاسم بالكامل' : 'Full Name';
  static String forgotPassword(bool isAr) =>
      isAr ? 'نسيت كلمة المرور؟' : 'Forgot Password?';
  static String resetPassword(bool isAr) =>
      isAr ? 'استعادة كلمة المرور' : 'Reset Password';
  static String rememberMe(bool isAr) => isAr ? 'تذكرني' : 'Remember me';
  static String noAccount(bool isAr) =>
      isAr ? 'ليس لديك حساب بعد؟' : "Don't have an account?";
  static String haveAccount(bool isAr) =>
      isAr ? 'لديك حساب بالفعل؟' : 'Already have an account?';

  // Verification 2-step
  static String step1EmailTitle(bool isAr) =>
      isAr ? 'الخطوة 1 من 2: تأكيد البريد' : 'Step 1 of 2: Email Verification';
  static String step2PhoneTitle(bool isAr) => isAr
      ? 'الخطوة 2 من 2: تأكيد الموبايل'
      : 'Step 2 of 2: Mobile SMS Verification';
  static String verifyEmailDesc(bool isAr) => isAr
      ? 'أرسلنا كود تحقق مكوّن من 6 أرقام إلى بريدك الإلكتروني.'
      : 'We sent a 6-digit verification code to your email inbox.';
  static String verifyPhoneDesc(bool isAr) => isAr
      ? 'تم تأكيد البريد بنجاح! أرسلنا كود تأكيد عبر رسالة SMS إلى هاتفك المحمول.'
      : 'Email verified! We sent a 6-digit code via SMS to your mobile phone.';
  static String enter6DigitCode(bool isAr) =>
      isAr ? 'أدخل كود التحقق (6 أرقام)' : 'Enter 6-digit verification code';
  static String resendCode(bool isAr) =>
      isAr ? 'إعادة إرسال الكود' : 'Resend Code';
  static String resendIn(bool isAr, int sec) =>
      isAr ? 'إعادة الإرسال بعد ($sec ث)' : 'Resend in (${sec}s)';
  static String verifyAndContinue(bool isAr) => isAr
      ? 'تأكيد البريد والمتابعة لـ SMS →'
      : 'Verify Email & Continue to SMS →';
  static String verifyAndActivate(bool isAr) => isAr
      ? 'تأكيد رقم الموبايل وتفعيل الحساب ✓'
      : 'Verify Mobile & Activate Account ✓';

  // Queue & Waiting logic
  static String liveQueueTitle(bool isAr) =>
      isAr ? 'متابعة دور العيادة الحي' : 'Live Clinic Queue';
  static String yourTurnNumber(bool isAr) =>
      isAr ? 'رقم دورك' : 'Your Ticket #';
  static String appointmentTime(bool isAr) =>
      isAr ? 'موعد الحجز' : 'Appointment Time';
  static String timeRemainingUntilVisit(bool isAr) =>
      isAr ? 'الوقت المتبقي للموعد' : 'Time Remaining';
  static String estimatedWaitTime(bool isAr) =>
      isAr ? 'وقت الانتظار المتوقع' : 'Estimated Wait Time';
  static String patientsAhead(bool isAr) =>
      isAr ? 'المرضى قبلك في القائمة' : 'Patients Ahead of You';
  static String clinicStatus(bool isAr) =>
      isAr ? 'حالة العيادة' : 'Clinic Status';
  static String doctorStatus(bool isAr) =>
      isAr ? 'حالة الطبيب' : 'Doctor Status';

  // Detailed statuses
  static String statusNotArrivedYet(bool isAr) =>
      isAr ? 'موعدك لم يحن بعد' : 'Not Yet Arrived';
  static String statusWaiting(bool isAr) =>
      isAr ? 'في الانتظار' : 'In Waiting Room';
  static String statusDoctorLate(bool isAr) =>
      isAr ? 'الطبيب متأخر قليلاً' : 'Doctor Slightly Delayed';
  static String statusYourTurn(bool isAr) =>
      isAr ? 'حان دورك - تفضل بالدخول' : 'Your Turn - Please Enter';
  static String statusInConsultation(bool isAr) =>
      isAr ? 'أنت داخل الكشف حالياً' : 'In Consultation Now';
  static String statusCompleted(bool isAr) =>
      isAr ? 'تم الكشف بنجاح' : 'Consultation Completed';
  static String updatingWaitEstimate(bool isAr) =>
      isAr ? 'سيتم تحديث وقت الانتظار قريباً' : 'Updating estimate shortly...';

  // AI Assistant
  static String aiTitle(bool isAr) =>
      isAr ? 'طبيب الذكاء الاصطناعي الذكي' : 'PulseOps AI Medical Assistant';
  static String aiSubtitle(bool isAr) => isAr
      ? 'استشر المساعد الطبي لمعرفة الأعراض الأولية، التحضير للكشف، وتوجيهك للقسم المناسب.'
      : 'Describe symptoms, receive triage advice, and prepare for your consultation.';
  static String aiDisclaimer(bool isAr) => isAr
      ? 'هذا المساعد يقدم توجيهات أولية ولا يغني عن استشارة الطبيب البشري في الحالات الطارئة.'
      : 'AI provides preliminary guidance only and does not replace emergency clinical care.';
  static String askQuestion(bool isAr) => isAr
      ? 'اكتب أعراضك أو استفسارك الطبي هنا...'
      : 'Type symptoms or health questions here...';
  static String send(bool isAr) => isAr ? 'إرسال' : 'Send';

  // Doctor Dashboard
  static String doctorQueueManager(bool isAr) =>
      isAr ? 'إدارة قائمة كشوفات اليوم' : "Today's Patient Queue";
  static String callNext(bool isAr) =>
      isAr ? 'استدعاء المريض التالي' : 'Call Next Patient';
  static String startConsultation(bool isAr) =>
      isAr ? 'بدء المعاينة الطبية' : 'Start Consultation';
  static String finishConsultation(bool isAr) =>
      isAr ? 'إنهاء الكشف وحفظ الروشتة' : 'Finish & Save EMR';
  static String delayQueue(bool isAr) =>
      isAr ? 'تأخير القائمة (15 دقيقة)' : 'Delay Queue (15 min)';
}
