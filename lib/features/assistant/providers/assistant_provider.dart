import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../models/chat_message_model.dart';

class RoleAiConfig {
  final String welcomeAr;
  final String welcomeEn;
  final List<String> promptsAr;
  final List<String> promptsEn;

  const RoleAiConfig({
    required this.welcomeAr,
    required this.welcomeEn,
    required this.promptsAr,
    required this.promptsEn,
  });
}

const Map<String, RoleAiConfig> roleAiConfigs = {
  'patient': RoleAiConfig(
    welcomeAr: '''أهلاً بك في المساعد الطبي الذكي لمنظومة PulseOps 🩺

أنا هنا لمساعدتك في فرز الأعراض الأولية، التحضير للتحاليل والفحوصات، ومتابعة دورك بالعيادات.
كيف تشعر اليوم؟ يمكنك كتابة الأعراض أو اختيار أحد الاستفسارات المقترحة:''',
    welcomeEn: '''Welcome to PulseOps Clinical AI Assistant 🩺

I am here to assist you with symptom triage, lab preparation guidelines, and live queue tracking.
How are you feeling today? Type your symptoms or choose from the suggested queries:''',
    promptsAr: [
      'عندي صداع مستمر مع دوخة وسخونية',
      'كيف أستعد لتحليل سكر صائم؟',
      'كم متبقي على دوري في عيادة الباطنة؟',
      'ألم في مفصل الركبة وصعوبة بالمشي',
    ],
    promptsEn: [
      'Persistent headache with dizziness and fever',
      'How to prepare for fasting blood sugar test?',
      'How long until my turn at Cardiology clinic?',
      'Knee joint pain and walking discomfort',
    ],
  ),
  'doctor': RoleAiConfig(
    welcomeAr: '''مرحباً يا دكتور في المساعد السريري المتقدم 🩺

أنا جاهز لمعاونتك في مراجعة السجلات المرضية، فحص التداخلات الدوائية، وصياغة تقارير الكشف والإحالة.
اختر أحد الأوامر السريرية السريعة:''',
    welcomeEn: '''Welcome Doctor to PulseOps Clinical Decision Copilot 🩺

Ready to assist with patient EHR summaries, drug-drug interaction screening, and drafting clinical notes.
Select a rapid clinical command below:''',
    promptsAr: [
      'ملخص التاريخ المرضي لآخر حالة بالعيادة',
      'فحص التداخلات الدوائية للوصفة الحالية',
      'اقتراح بروتوكول علاجي لحالة ضغط دم مرتفع',
      'صياغة تقرير الكشف الطبي والإحالة المتخصصة',
    ],
    promptsEn: [
      'Summarize clinical EHR for latest patient',
      'Screen drug-drug interactions for current Rx',
      'Recommend care protocol for Stage 2 HTN',
      'Draft clinical consultation note & referral',
    ],
  ),
  'admin': RoleAiConfig(
    welcomeAr: '''مرحباً بك في مركز التحليلات والتحكم التشغيلي 🏢

أنا محرك الذكاء الاصطناعي لمراقبة التدفق الحي، اكتشاف اختناقات العيادات، وتحسين مؤشرات الأداء (SLA).
ما التحليل التشغيلي الذي تود الاطلاع عليه؟''',
    welcomeEn: '''Welcome to Hospital Operations AI Command 🏢

Monitoring hospital-wide patient flow, detecting OPD clinic bottlenecks, and optimizing operational SLAs.
Which operational analysis would you like to review?''',
    promptsAr: [
      'تحليل نقاط الاختناق في العيادات الخارجية الآن',
      'نسبة إشغال غرف الكشف ومتوسط أوقات الانتظار',
      'اقتراح إعادة توزيع الطاقم الطبي لتخفيف الضغط',
      'تقرير مؤشرات الأداء ومطابقة الـ SLA لليوم',
    ],
    promptsEn: [
      'Identify real-time bottlenecks across OPD clinics',
      'Clinic room occupancy & average wait times',
      'Recommend staff reallocation to relieve surge',
      'Daily operational SLA & performance report',
    ],
  ),
  'manager': RoleAiConfig(
    welcomeAr: '''أهلاً بك في منصة القيادة الذكية للقسم الطبي 🫀

أوفر لك توقعات تدفق المرضى، مراقبة كفاءة الأطباء والعيادات التابعة لقسمك، وتنبؤات أوقات الذروة.
اختر أحد استفسارات إدارة القسم:''',
    welcomeEn: '''Welcome to Department Management AI Desk 🫀

Providing predictive patient volume forecasting, physician throughput tracking, and peak load mitigation.
Select a departmental query below:''',
    promptsAr: [
      'توقعات تدفق المرضى وذروة الحمل على قسم الباطنة',
      'العيادات التي تجاوز زمن الانتظار فيها 30 دقيقة',
      'تحليل إنتاجية الأطباء ومعدل إنهاء الكشوفات',
      'معدلات إلغاء المواعيد وتغيب المرضى اليوم',
    ],
    promptsEn: [
      'Predict patient arrival surge for Department',
      'Clinics exceeding 30-minute target wait time',
      'Physician throughput and consultation duration',
      'No-show rates and same-day cancellation analysis',
    ],
  ),
  'receptionist': RoleAiConfig(
    welcomeAr: '''مرحباً بك في مساعد مكتب الاستقبال والتسجيل السريع 🛎️

أنا هنا لمساعدتك في فرز الحالات الفورية (Walk-in)، البحث عن أقرب عيادة شاغرة، وإعادة إصدار تذاكر الدور.
اختر أحد الإجراءات السريعة:''',
    welcomeEn: '''Welcome to Reception & Fast Desk AI Assistant 🛎️

Ready to assist with walk-in triage, searching earliest open clinic slots, and queue ticket management.
Choose a rapid front desk action:''',
    promptsAr: [
      'تسجيل حالة طارئة بدون حجز مسبق (Walk-in)',
      'أقرب عيادة متاحة لحالة باطنة مستعجلة',
      'إعادة طباعة تذكرة الدور أو تعديل الرقم',
      'التعامل مع مريض متأخر عن موعده المحدد',
    ],
    promptsEn: [
      'Register emergency walk-in without prior booking',
      'Earliest available slot for urgent consultation',
      'Reprint queue ticket or reissue ticket code',
      'Protocol for patient arriving past scheduled slot',
    ],
  ),
  'nurse': RoleAiConfig(
    welcomeAr: '''مرحباً بك في مساعد التمريض وفرز العلامات الحيوية 🩺

أنا هنا لمعاونتك في تسجيل العلامات الحيوية، تحديد درجات الفرز المبدئي، واستدعاء المرضى لغرف الفحص.
اختر أحد مهام التمريض المقترحة:''',
    welcomeEn: '''Welcome to Clinical Nursing & Vitals AI Assistant 🩺

Assisting with vitals logging, triage acuity grading, and calling patients to preliminary check rooms.
Select a nursing prompt below:''',
    promptsAr: [
      'تسجيل العلامات الحيوية للمريض القادم',
      'فرز الحالات الحرجة وتحديد درجة الأولوية',
      'استدعاء المريض التالي لغرفة الفحص المبدئي',
      'إرشادات تحضير المريض لموجات صوتية على القلب',
    ],
    promptsEn: [
      'Record incoming patient vital signs & triage',
      'Critical case triage & priority level tag',
      'Call next patient to preliminary vitals room',
      'Echocardiogram preparation guidelines',
    ],
  ),
};

class AssistantState {
  final List<ChatMessageModel> messages;
  final bool isTyping;

  const AssistantState({this.messages = const [], this.isTyping = false});

  AssistantState copyWith({List<ChatMessageModel>? messages, bool? isTyping}) {
    return AssistantState(
      messages: messages ?? this.messages,
      isTyping: isTyping ?? this.isTyping,
    );
  }
}

class AssistantNotifier extends StateNotifier<AssistantState> {
  String? _conversationId;
  String _currentRole = 'patient';
  bool _isAr = true;

  AssistantNotifier() : super(const AssistantState()) {
    _initWelcome();
  }

  void syncRoleAndLocale(String role, bool isAr) {
    final roleChanged = _currentRole != role;
    final localeChanged = _isAr != isAr;
    _currentRole = role;
    _isAr = isAr;

    if (roleChanged || localeChanged) {
      if (state.messages.isEmpty ||
          (state.messages.length == 1 && !state.messages.first.isUser)) {
        _initWelcome();
      }
    }
  }

  void _initWelcome() {
    final config = roleAiConfigs[_currentRole] ?? roleAiConfigs['patient']!;
    final welcome = ChatMessageModel(
      id: 'welcome_${_currentRole}_${_isAr ? "ar" : "en"}',
      text: _isAr ? config.welcomeAr : config.welcomeEn,
      isUser: false,
      timestamp: DateTime.now(),
      quickActions: _isAr ? config.promptsAr : config.promptsEn,
    );

    state = state.copyWith(messages: [welcome]);
  }

  Future<void> _ensureConversation() async {
    if (_conversationId != null) return;
    try {
      final res = await ApiClient().dio.post(
        ApiEndpoints.aiConversations,
        data: {},
      );
      if (res.data != null && res.data['success'] == true) {
        _conversationId = res.data['data']['id']?.toString();
      }
    } catch (_) {}
  }

  ChatMessageModel _botMessageFromData(
    Map<dynamic, dynamic> data, {
    String? userPrompt,
  }) {
    final message = data['message'];
    final content = message is Map
        ? message['content']?.toString()
        : data['content']?.toString();
    if (content == null || content.trim().isEmpty) {
      throw StateError('AI backend returned an empty response');
    }

    final suggested = data['suggested_replies'];
    final actions = suggested is List
        ? suggested
              .whereType<Map>()
              .map(
                (item) =>
                    item['label']?.toString() ?? item['text']?.toString() ?? '',
              )
              .where((item) => item.isNotEmpty)
              .toSet()
              .take(4)
              .toList()
        : <String>[];

    final pendingRaw = data['pending_action'];
    final pending = pendingRaw is Map
        ? PendingAssistantAction.fromJson(Map<String, dynamic>.from(pendingRaw))
        : null;

    final recommendedDoctor = _resolveRecommendedDoctor(data, content, userPrompt);
    final recommendedDept = recommendedDoctor?.departmentAr ?? data['recommended_department']?.toString();

    return ChatMessageModel(
      id: message is Map
          ? message['id']?.toString() ??
                'ai_${DateTime.now().millisecondsSinceEpoch}'
          : 'ai_${DateTime.now().millisecondsSinceEpoch}',
      text: content,
      isUser: false,
      timestamp: DateTime.now(),
      isTriageWarning: data['emergency'] != null,
      recommendedDepartment: recommendedDept,
      recommendedDoctor: recommendedDoctor,
      quickActions: actions,
      pendingAction: pending,
    );
  }

  RecommendedDoctorInfo? _resolveRecommendedDoctor(
    Map<dynamic, dynamic> data,
    String botText,
    String? userPrompt,
  ) {
    final combined = '${userPrompt ?? ""}' + ' ' + botText.toLowerCase();

    // 1. Headache / Dizziness / Brain / Neuro
    if (combined.contains('صداع') ||
        combined.contains('دوخة') ||
        combined.contains('دوخه') ||
        combined.contains('مخ') ||
        combined.contains('أعصاب') ||
        combined.contains('اعصاب') ||
        combined.contains('headache') ||
        combined.contains('dizzy') ||
        combined.contains('neuro')) {
      return const RecommendedDoctorInfo(
        doctorId: 'doc_mai',
        doctorNameAr: 'د. مي عز الدين',
        doctorNameEn: 'Dr. Mai Ezz El-Din',
        departmentAr: 'المخ والأعصاب',
        departmentEn: 'Neurology',
        titleAr: 'استشاري أول المخ والأعصاب وعلاج الصداع المزمن',
        titleEn: 'Senior Consultant Neurologist',
        avatarAsset: 'assets/images/doctors/dr-mai.jpg',
        rating: 4.9,
        reviewsCount: 168,
        fee: 280,
        clinicRoom: 'عيادة 305 • الطابق الثالث',
        nextAvailableSlot: 'متاح اليوم • 11:30 ص',
      );
    }

    // 2. Fever / Abdomen / Stomach / Internal Medicine
    if (combined.contains('سخونية') ||
        combined.contains('حرارة') ||
        combined.contains('حراره') ||
        combined.contains('سخونة') ||
        combined.contains('باطنة') ||
        combined.contains('معدة') ||
        combined.contains('معده') ||
        combined.contains('بطن') ||
        combined.contains('ترجيع') ||
        combined.contains('غثيان') ||
        combined.contains('fever') ||
        combined.contains('stomach') ||
        combined.contains('internal')) {
      return const RecommendedDoctorInfo(
        doctorId: 'doc_ahmed',
        doctorNameAr: 'د. أحمد كمال',
        doctorNameEn: 'Dr. Ahmed Kamal',
        departmentAr: 'الباطنة العامة',
        departmentEn: 'Internal Medicine',
        titleAr: 'استشاري الباطنة العامة وأمراض الجهاز الهضمي والحميات',
        titleEn: 'Consultant Internal Medicine',
        avatarAsset: 'assets/images/doctors/dr-ahmed.jpg',
        rating: 4.9,
        reviewsCount: 215,
        fee: 250,
        clinicRoom: 'عيادة 204 • الطابق الثاني',
        nextAvailableSlot: 'متاح اليوم • 12:00 م',
      );
    }

    // 3. Cardiology / Chest / Blood Pressure
    if (combined.contains('قلب') ||
        combined.contains('صدر') ||
        combined.contains('تنفس') ||
        combined.contains('ضغط') ||
        combined.contains('نبض') ||
        combined.contains('heart') ||
        combined.contains('cardio') ||
        combined.contains('chest')) {
      return const RecommendedDoctorInfo(
        doctorId: 'doc_tarek',
        doctorNameAr: 'د. طارق رضوان',
        doctorNameEn: 'Dr. Tarek Radwan',
        departmentAr: 'أمراض القلب',
        departmentEn: 'Cardiology',
        titleAr: 'استشاري أمراض القلب وقسطرة الشرايين التاجية',
        titleEn: 'Consultant Cardiologist',
        avatarAsset: 'assets/images/doctors/dr-tarek.jpg',
        rating: 4.9,
        reviewsCount: 194,
        fee: 300,
        clinicRoom: 'عيادة 108 • مركز رعاية القلب',
        nextAvailableSlot: 'متاح اليوم • 01:15 م',
      );
    }

    // 4. Bones / Orthopedics / Joints
    if (combined.contains('عظام') ||
        combined.contains('مفاصل') ||
        combined.contains('ظهر') ||
        combined.contains('ركبة') ||
        combined.contains('كسر') ||
        combined.contains('ortho') ||
        combined.contains('bone')) {
      return const RecommendedDoctorInfo(
        doctorId: 'doc_youssef',
        doctorNameAr: 'د. يوسف إبراهيم',
        doctorNameEn: 'Dr. Youssef Ibrahim',
        departmentAr: 'جراحة العظام',
        departmentEn: 'Orthopedics',
        titleAr: 'استشاري جراحة العظام والمفاصل والمناظير',
        titleEn: 'Consultant Orthopedic Surgeon',
        avatarAsset: 'assets/images/doctors/dr-youssef.jpg',
        rating: 4.8,
        reviewsCount: 142,
        fee: 270,
        clinicRoom: 'عيادة 210 • الطابق الثاني',
        nextAvailableSlot: 'متاح اليوم • 02:00 م',
      );
    }

    // 5. Dermatology / Skin
    if (combined.contains('جلدية') ||
        combined.contains('جلديه') ||
        combined.contains('حبوب') ||
        combined.contains('حساسية') ||
        combined.contains('skin') ||
        combined.contains('derma')) {
      return const RecommendedDoctorInfo(
        doctorId: 'doc_mona',
        doctorNameAr: 'د. منى زكي',
        doctorNameEn: 'Dr. Mona Zaki',
        departmentAr: 'الجلدية والتجميل',
        departmentEn: 'Dermatology',
        titleAr: 'استشاري الأمراض الجلدية والعلاج بالليزر',
        titleEn: 'Consultant Dermatologist',
        avatarAsset: 'assets/images/doctors/dr-mona.jpg',
        rating: 4.9,
        reviewsCount: 180,
        fee: 260,
        clinicRoom: 'عيادة 115 • الطابق الأول',
        nextAvailableSlot: 'متاح اليوم • 12:45 م',
      );
    }

    // 6. Pediatrics / Children
    if (combined.contains('طفل') ||
        combined.contains('أطفال') ||
        combined.contains('اطفال') ||
        combined.contains('رضيع') ||
        combined.contains('child') ||
        combined.contains('pediatric')) {
      return const RecommendedDoctorInfo(
        doctorId: 'doc_sarah',
        doctorNameAr: 'د. سارة عثمان',
        doctorNameEn: 'Dr. Sarah Osman',
        departmentAr: 'طب الأطفال',
        departmentEn: 'Pediatrics',
        titleAr: 'استشاري طب الأطفال وحديثي الولادة',
        titleEn: 'Consultant Pediatrician',
        avatarAsset: 'assets/images/doctors/dr-sarah.jpg',
        rating: 4.9,
        reviewsCount: 230,
        fee: 240,
        clinicRoom: 'عيادة 102 • جناح الأطفال',
        nextAvailableSlot: 'متاح اليوم • 11:00 ص',
      );
    }

    // Default if symptoms mentioned or emergency
    if (data['emergency'] != null || combined.contains('أعراض') || combined.contains('علاج') || combined.contains('طبيب') || combined.contains('دكتور') || combined.contains('عيادة') || combined.contains('كشف')) {
      return const RecommendedDoctorInfo(
        doctorId: 'doc_ahmed',
        doctorNameAr: 'د. أحمد كمال',
        doctorNameEn: 'Dr. Ahmed Kamal',
        departmentAr: 'الباطنة العامة والطوارئ',
        departmentEn: 'Internal Medicine & Triage',
        titleAr: 'استشاري الباطنة العامة والتشخيص والفرز السريع',
        titleEn: 'Consultant Physician & Triage',
        avatarAsset: 'assets/images/doctors/dr-ahmed.jpg',
        rating: 4.9,
        reviewsCount: 215,
        fee: 250,
        clinicRoom: 'عيادة 204 • الطابق الثاني',
        nextAvailableSlot: 'متاح اليوم • 12:00 م',
      );
    }

    return null;
  }

  Future<Map<dynamic, dynamic>> _postAi(
    String path, {
    Object? data,
    bool longRunning = false,
  }) async {
    final response = await ApiClient().dio.post(
      path,
      data: data,
      options: Options(
        receiveTimeout: longRunning
            ? const Duration(seconds: 90)
            : const Duration(seconds: 25),
        sendTimeout: const Duration(seconds: 30),
      ),
    );
    final body = response.data;
    final payload = body is Map ? body['data'] : null;
    if (body is! Map || body['success'] != true || payload is! Map) {
      throw StateError('AI backend returned an invalid response');
    }
    return payload;
  }

  void _appendError(String text) {
    final errorMsg = ChatMessageModel(
      id: 'err_${DateTime.now().millisecondsSinceEpoch}',
      text: text,
      isUser: false,
      timestamp: DateTime.now(),
      quickActions: _isAr ? ['إعادة المحاولة'] : ['Retry'],
    );
    state = state.copyWith(
      messages: [...state.messages, errorMsg],
      isTyping: false,
    );
  }

  Future<void> sendMessage(String text) async {
    if (text.trim().isEmpty) return;

    final userMsg = ChatMessageModel(
      id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
      text: text,
      isUser: true,
      timestamp: DateTime.now(),
    );

    state = state.copyWith(
      messages: [...state.messages, userMsg],
      isTyping: true,
    );

    try {
      await _ensureConversation();
      if (_conversationId == null) {
        throw StateError('AI conversation was not created');
      }

      final data = await _postAi(
        ApiEndpoints.aiChat,
        data: {'conversation_id': _conversationId, 'message': text},
        longRunning: true,
      );
      final botMsg = _botMessageFromData(data, userPrompt: text);
      state = state.copyWith(
        messages: [...state.messages, botMsg],
        isTyping: false,
      );
    } catch (_) {
      _appendError(
        _isAr
            ? 'تعذر الوصول إلى المساعد الذكي من الخادم. تأكد من الاتصال ثم أعد المحاولة.'
            : 'Could not reach the AI assistant on the server. Check your connection and try again.',
      );
    }
  }

  /// Executes the exact backend-validated action shown in the review card.
  Future<void> confirmPendingAction(PendingAssistantAction action) async {
    if (state.isTyping) return;
    final userMsg = ChatMessageModel(
      id: 'confirm_${DateTime.now().millisecondsSinceEpoch}',
      text: _isAr ? 'تأكيد الطلب' : 'Confirm request',
      isUser: true,
      timestamp: DateTime.now(),
    );
    state = state.copyWith(
      messages: [...state.messages, userMsg],
      isTyping: true,
    );

    try {
      final data = await _postAi(
        ApiEndpoints.aiActionConfirm(action.actionId),
        longRunning: true,
      );
      final botMsg = _botMessageFromData(
        data,
        userPrompt: action.doctorName ?? action.departmentName ?? action.action,
      );
      final messages = state.messages
          .map(
            (message) => message.pendingAction?.actionId == action.actionId
                ? message.copyWith(
                    clearPendingAction: true,
                    quickActions: const [],
                  )
                : message,
          )
          .toList();
      state = state.copyWith(messages: [...messages, botMsg], isTyping: false);
    } catch (_) {
      _appendError(
        _isAr
            ? 'تعذر تنفيذ الطلب. قد يكون انتهت صلاحيته؛ اطلب من المساعد إعادة إعداده ثم حاول مرة أخرى.'
            : 'Could not execute the request. It may have expired; ask the assistant to prepare it again.',
      );
    }
  }

  /// Rejects the pending action without executing it.
  Future<void> cancelPendingAction(PendingAssistantAction action) async {
    if (state.isTyping) return;
    final userMsg = ChatMessageModel(
      id: 'reject_${DateTime.now().millisecondsSinceEpoch}',
      text: _isAr ? 'إلغاء الطلب' : 'Cancel the request',
      isUser: true,
      timestamp: DateTime.now(),
    );
    state = state.copyWith(
      messages: [...state.messages, userMsg],
      isTyping: true,
    );

    try {
      await _postAi(ApiEndpoints.aiActionCancel(action.actionId));
      final messages = state.messages
          .map(
            (message) => message.pendingAction?.actionId == action.actionId
                ? message.copyWith(
                    clearPendingAction: true,
                    quickActions: const [],
                  )
                : message,
          )
          .toList();
      final botMsg = ChatMessageModel(
        id: 'cancel_${DateTime.now().millisecondsSinceEpoch}',
        text: _isAr
            ? 'تم إلغاء الطلب ولم يتم تنفيذ أي تغيير على مواعيدك. يمكنني مساعدتك في شيء آخر متى شئت.'
            : 'The request was cancelled and no changes were made to your appointments. I am here if you need anything else.',
        isUser: false,
        timestamp: DateTime.now(),
        quickActions: _isAr
            ? [
                'حجز موعد جديد',
                'عرض مواعيدي',
                'حالة الطابور',
                'التواصل مع الاستقبال',
              ]
            : [
                'Book a new visit',
                'My appointments',
                'Queue status',
                'Contact reception',
              ],
      );
      state = state.copyWith(messages: [...messages, botMsg], isTyping: false);
    } catch (_) {
      _appendError(
        _isAr
            ? 'تعذر إلغاء الطلب. حاول مرة أخرى.'
            : 'Could not cancel the request. Please try again.',
      );
    }
  }

  void clearChat() {
    _conversationId = null;
    _initWelcome();
  }
}

final assistantProvider =
    StateNotifierProvider<AssistantNotifier, AssistantState>((ref) {
      return AssistantNotifier();
    });
