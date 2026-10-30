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

    final recommendedDoctors = _resolveRecommendedDoctors(data, content, userPrompt);
    final recommendedDept = recommendedDoctors.isNotEmpty
        ? recommendedDoctors.first.departmentAr
        : data['recommended_department']?.toString();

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
      recommendedDoctors: recommendedDoctors,
      quickActions: actions,
      pendingAction: pending,
    );
  }

  bool _hasMedicalComplaint(String prompt) {
    final p = prompt.trim().toLowerCase();
    if (p.isEmpty) return false;

    if (p == 'السلام عليكم' ||
        p == 'مرحبا' ||
        p == 'مرحباً' ||
        p == 'شكرا' ||
        p == 'شكراً' ||
        p == 'تمام' ||
        p == 'اوك' ||
        p == 'نعم' ||
        p == 'لا' ||
        p.startsWith('الغاء') ||
        p.startsWith('إلغاء') ||
        p.contains('تأكيد') ||
        p.contains('مواعيد العمل') ||
        p.contains('عنوان') ||
        p.contains('مكان المستشفى')) {
      return false;
    }

    final symptomWords = [
      'ألم', 'الم', 'وجع', 'واجعني', 'يوجعني', 'بيوجعني', 'تعب', 'تعبان',
      'مغص', 'صداع', 'مصدع', 'راسي', 'رأسي', 'شقيقة', 'دوخة', 'دوخه', 'دوار',
      'حرارة', 'سخونة', 'سخونية', 'حمى', 'ترجيع', 'استفراغ', 'غثيان',
      'اسهال', 'إسهال', 'امساك', 'إمساك', 'حرقان', 'حموضة', 'قولون',
      'صدر', 'صدري', 'قلب', 'نبض', 'ضغط', 'نهجان', 'ضيق تنفس', 'تنفس',
      'كحة', 'سعال', 'بلغم', 'زكام', 'رشح', 'جيوب',
      'عظام', 'مفاصل', 'مفصل', 'غضروف', 'انزلاق', 'فقرات', 'عمود فقري',
      'ظهر', 'ظهري', 'رقبة', 'رقبتي', 'كتف', 'كتفي', 'ركبة', 'ركبتي', 'رجلي',
      'كسر', 'التواء', 'عرق النسا',
      'جلد', 'جلدية', 'حكة', 'هرش', 'حبوب', 'طفح', 'حساسية',
      'عين', 'عيني', 'تشوش', 'رؤية', 'نظر',
      'اذن', 'أذن', 'ودني', 'حلق', 'لوز', 'بلعوم',
      'طفل', 'اطفال', 'أطفال', 'رضيع', 'ابني', 'بنتي',
      'pain', 'ache', 'hurts', 'fever', 'cough', 'vomit', 'nausea', 'dizzy',
      'headache', 'stomach', 'chest', 'breath', 'spine', 'bone', 'joint',
    ];

    return symptomWords.any((kw) => p.contains(kw));
  }

  List<RecommendedDoctorInfo> _resolveRecommendedDoctors(
    Map<dynamic, dynamic> data,
    String botText,
    String? userPrompt,
  ) {
    final prompt = (userPrompt ?? '').trim().toLowerCase();

    // STRICT: Only suggest doctor cards if patient has an explicit symptom or medical emergency
    if (!_hasMedicalComplaint(prompt) && data['emergency'] == null) {
      return const [];
    }

    final deptFromData = (data['recommended_department'] ?? '').toString().toLowerCase();
    final combined = '$prompt ${botText.toLowerCase()} $deptFromData';

    // 1. Bones & Spine (العظام والعمود الفقري والمفاصل)
    if (deptFromData.contains('عظام') ||
        deptFromData.contains('ortho') ||
        combined.contains('ظهر') ||
        combined.contains('واجعني') ||
        combined.contains('يوجعني') ||
        combined.contains('بيوجعني') ||
        combined.contains('فقرات') ||
        combined.contains('عمود فقري') ||
        combined.contains('انزلاق') ||
        combined.contains('غضروف') ||
        combined.contains('ديسك') ||
        combined.contains('عرق النسا') ||
        combined.contains('ركبة') ||
        combined.contains('ركبه') ||
        combined.contains('مفصل') ||
        combined.contains('مفاصل') ||
        combined.contains('عظام') ||
        combined.contains('كسر') ||
        combined.contains('كتف') ||
        combined.contains('رجلي') ||
        combined.contains('ortho') ||
        combined.contains('bone') ||
        combined.contains('spine')) {
      return const [
        RecommendedDoctorInfo(
          doctorId: '09405a69-6796-4a11-9965-3d7cc93af3d7',
          doctorNameAr: 'د. زياد البنا',
          doctorNameEn: 'Dr. Ziad El-Banna',
          departmentAr: 'جراحة العظام والمفاصل',
          departmentEn: 'Orthopedics',
          hospitalId: '04b71790-9cbb-4698-b8ba-e4f88a54e0ed',
          hospitalNameAr: 'مستشفى الجيزة التخصصي',
          hospitalNameEn: 'Giza Specialist Hospital',
          titleAr: 'استشاري جراحة العظام والعمود الفقري والمناظير',
          titleEn: 'Consultant Orthopedic & Arthroscopy Surgeon',
          fee: 350,
          rating: 4.9,
          reviewsCount: 194,
          clinicRoom: 'عيادة 204 • مبنى الاستشاريين',
          nextAvailableSlot: 'متاح اليوم',
        ),
        RecommendedDoctorInfo(
          doctorId: '445fa403-402f-49d4-8282-86f259199ea8',
          doctorNameAr: 'د. خالد الصاوي',
          doctorNameEn: 'Dr. Khaled El-Sawy',
          departmentAr: 'جراحة العظام والمفاصل',
          departmentEn: 'Orthopedics',
          hospitalId: 'c8764ef1-ea3e-4047-a4fb-86b11ba7a619',
          hospitalNameAr: 'مستشفى الشفاء الدولي',
          hospitalNameEn: 'Al-Shifa International Hospital',
          titleAr: 'استشاري جراحة العظام وتبديل المفاصل',
          titleEn: 'Consultant Orthopedic Surgeon',
          fee: 350,
          rating: 4.8,
          reviewsCount: 162,
          clinicRoom: 'عيادة 108 • جناح الجراحة',
          nextAvailableSlot: 'متاح اليوم',
        ),
        RecommendedDoctorInfo(
          doctorId: '00b6ca88-76bc-4012-9209-1d73370e4e44',
          doctorNameAr: 'د. رانيا البنا',
          doctorNameEn: 'Dr. Rania El-Banna',
          departmentAr: 'جراحة العظام والمفاصل',
          departmentEn: 'Orthopedics',
          hospitalId: 'a36d7ab1-4406-4aa9-896b-2e09af620c9d',
          hospitalNameAr: 'مجموعة الإسكندرية الطبية',
          hospitalNameEn: 'Alexandria Medical Group',
          titleAr: 'استشاري علاج آلام العمود الفقري والمفاصل',
          titleEn: 'Consultant Spine & Joint Specialist',
          fee: 350,
          rating: 4.9,
          reviewsCount: 148,
          clinicRoom: 'عيادة 310 • الطابق الثالث',
          nextAvailableSlot: 'متاح اليوم',
        ),
      ];
    }

    // 2. Neurology & Headache (المخ والأعصاب والصداع)
    if (combined.contains('صداع') ||
        combined.contains('مصدع') ||
        combined.contains('دوخة') ||
        combined.contains('دوخه') ||
        combined.contains('دوار') ||
        combined.contains('راسي') ||
        combined.contains('رأسي') ||
        combined.contains('شقيقة') ||
        combined.contains('تنميل') ||
        combined.contains('أعصاب') ||
        combined.contains('اعصاب') ||
        combined.contains('مخ') ||
        combined.contains('headache') ||
        combined.contains('dizzy') ||
        combined.contains('neuro')) {
      return const [
        RecommendedDoctorInfo(
          doctorId: '8446d0f7-6b18-42d2-a61d-af957d599bad',
          doctorNameAr: 'د. هبة مجدي',
          doctorNameEn: 'Dr. Heba Magdy',
          departmentAr: 'المخ والأعصاب',
          departmentEn: 'Neurology',
          hospitalId: 'c8764ef1-ea3e-4047-a4fb-86b11ba7a619',
          hospitalNameAr: 'مستشفى الشفاء الدولي',
          hospitalNameEn: 'Al-Shifa International Hospital',
          titleAr: 'استشاري أول المخ والأعصاب وعلاج الصداع المزمن',
          titleEn: 'Senior Consultant Neurologist',
          fee: 350,
          rating: 4.9,
          reviewsCount: 210,
          clinicRoom: 'عيادة 305 • الطابق الثالث',
          nextAvailableSlot: 'متاح اليوم',
        ),
        RecommendedDoctorInfo(
          doctorId: '661ff8d3-df9b-4db6-9090-f9185651a648',
          doctorNameAr: 'د. سامح صبحي',
          doctorNameEn: 'Dr. Sameh Sobhy',
          departmentAr: 'المخ والأعصاب',
          departmentEn: 'Neurology',
          hospitalId: '04b71790-9cbb-4698-b8ba-e4f88a54e0ed',
          hospitalNameAr: 'مستشفى الجيزة التخصصي',
          hospitalNameEn: 'Giza Specialist Hospital',
          titleAr: 'استشاري المخ والأعصاب والاضطرابات العصبية',
          titleEn: 'Consultant Neurologist',
          fee: 350,
          rating: 4.8,
          reviewsCount: 175,
          clinicRoom: 'عيادة 212 • الطابق الثاني',
          nextAvailableSlot: 'متاح اليوم',
        ),
        RecommendedDoctorInfo(
          doctorId: '75bbe3a8-f6ae-4228-a11a-069c7858c91d',
          doctorNameAr: 'د. هاني عادل',
          doctorNameEn: 'Dr. Hany Adel',
          departmentAr: 'المخ والأعصاب',
          departmentEn: 'Neurology',
          hospitalId: '8048011a-e463-4c29-98aa-ecccf63e75b8',
          hospitalNameAr: 'مستشفى القاهرة العام',
          hospitalNameEn: 'Cairo General Hospital',
          titleAr: 'استشاري المخ والأعصاب والجلطات الدماغية',
          titleEn: 'Consultant Neurologist',
          fee: 350,
          rating: 4.9,
          reviewsCount: 189,
          clinicRoom: 'عيادة 118 • الطابق الأول',
          nextAvailableSlot: 'متاح اليوم',
        ),
      ];
    }

    // 3. Cardiology & Chest (القلب والأوعية الدموية)
    if (combined.contains('قلب') ||
        combined.contains('صدر') ||
        combined.contains('صدري') ||
        combined.contains('تنفس') ||
        combined.contains('ضغط') ||
        combined.contains('نبض') ||
        combined.contains('نهجان') ||
        combined.contains('heart') ||
        combined.contains('cardio') ||
        combined.contains('chest')) {
      return const [
        RecommendedDoctorInfo(
          doctorId: '0979b29c-eb1c-4352-8976-9dcab8b061b9',
          doctorNameAr: 'د. حسن كامل',
          doctorNameEn: 'Dr. Hassan Kamel',
          departmentAr: 'أمراض القلب والأوعية الدموية',
          departmentEn: 'Cardiology',
          hospitalId: 'c8764ef1-ea3e-4047-a4fb-86b11ba7a619',
          hospitalNameAr: 'مستشفى الشفاء الدولي',
          hospitalNameEn: 'Al-Shifa International Hospital',
          titleAr: 'استشاري أمراض القلب وقسطرة الشرايين التاجية',
          titleEn: 'Consultant Cardiologist & Angioplasty',
          fee: 350,
          rating: 4.9,
          reviewsCount: 240,
          clinicRoom: 'عيادة 108 • مركز رعاية القلب',
          nextAvailableSlot: 'متاح اليوم',
        ),
        RecommendedDoctorInfo(
          doctorId: '4dc8f065-6719-47e5-ad53-1c3d9d92145d',
          doctorNameAr: 'د. أحمد حسن',
          doctorNameEn: 'Dr. Ahmed Hassan',
          departmentAr: 'أمراض القلب والأوعية الدموية',
          departmentEn: 'Cardiology',
          hospitalId: '8048011a-e463-4c29-98aa-ecccf63e75b8',
          hospitalNameAr: 'مستشفى القاهرة العام',
          hospitalNameEn: 'Cairo General Hospital',
          titleAr: 'استشاري القلب ورعاية الحالات الحرجة',
          titleEn: 'Consultant Cardiologist',
          fee: 350,
          rating: 4.8,
          reviewsCount: 198,
          clinicRoom: 'عيادة 206 • الطابق الثاني',
          nextAvailableSlot: 'متاح اليوم',
        ),
        RecommendedDoctorInfo(
          doctorId: '79362c5c-d2e9-4e39-bcc7-cec9d6970cbf',
          doctorNameAr: 'د. آية البنا',
          doctorNameEn: 'Dr. Aya El-Banna',
          departmentAr: 'أمراض القلب والأوعية الدموية',
          departmentEn: 'Cardiology',
          hospitalId: '04b71790-9cbb-4698-b8ba-e4f88a54e0ed',
          hospitalNameAr: 'مستشفى الجيزة التخصصي',
          hospitalNameEn: 'Giza Specialist Hospital',
          titleAr: 'استشاري كهرباء القلب والموجات الصوتية',
          titleEn: 'Consultant Echocardiography & Cardiology',
          fee: 350,
          rating: 4.9,
          reviewsCount: 165,
          clinicRoom: 'عيادة 115 • الطابق الأول',
          nextAvailableSlot: 'متاح اليوم',
        ),
      ];
    }

    // 4. ENT (الأنف والأذن والحنجرة)
    if (combined.contains('اذن') ||
        combined.contains('أذن') ||
        combined.contains('ودني') ||
        combined.contains('أنف') ||
        combined.contains('انف') ||
        combined.contains('حلق') ||
        combined.contains('حنجرة') ||
        combined.contains('لوز') ||
        combined.contains('بلعوم') ||
        combined.contains('جيوب') ||
        combined.contains('ent') ||
        combined.contains('throat') ||
        combined.contains('ear')) {
      return const [
        RecommendedDoctorInfo(
          doctorId: '7cb9663d-a944-41a6-9269-f211bee44425',
          doctorNameAr: 'د. هاني كامل',
          doctorNameEn: 'Dr. Hany Kamel',
          departmentAr: 'الأنف والأذن والحنجرة',
          departmentEn: 'Ear, Nose and Throat',
          hospitalId: 'c8764ef1-ea3e-4047-a4fb-86b11ba7a619',
          hospitalNameAr: 'مستشفى الشفاء الدولي',
          hospitalNameEn: 'Al-Shifa International Hospital',
          titleAr: 'استشاري جراحة الأنف والأذن والحنجرة والمناظير',
          titleEn: 'Consultant ENT Surgeon',
          fee: 350,
          rating: 4.9,
          reviewsCount: 205,
          clinicRoom: 'عيادة 214 • الطابق الثاني',
          nextAvailableSlot: 'متاح اليوم',
        ),
        RecommendedDoctorInfo(
          doctorId: '9428e9a2-b114-4f3b-9ba9-5f20a3235350',
          doctorNameAr: 'د. عمر صبحي',
          doctorNameEn: 'Dr. Omar Sobhy',
          departmentAr: 'الأنف والأذن والحنجرة',
          departmentEn: 'Ear, Nose and Throat',
          hospitalId: '04b71790-9cbb-4698-b8ba-e4f88a54e0ed',
          hospitalNameAr: 'مستشفى الجيزة التخصصي',
          hospitalNameEn: 'Giza Specialist Hospital',
          titleAr: 'استشاري أمراض الأذن والسمعيات والاتزان',
          titleEn: 'Consultant ENT & Audiology',
          fee: 350,
          rating: 4.8,
          reviewsCount: 170,
          clinicRoom: 'عيادة 104 • جناح الاستشاريين',
          nextAvailableSlot: 'متاح اليوم',
        ),
        RecommendedDoctorInfo(
          doctorId: '2224cd2f-d1d1-4236-8fe9-ffbf611a7d2d',
          doctorNameAr: 'د. شريف البنا',
          doctorNameEn: 'Dr. Sherif El-Banna',
          departmentAr: 'الأنف والأذن والحنجرة',
          departmentEn: 'Ear, Nose and Throat',
          hospitalId: 'a36d7ab1-4406-4aa9-896b-2e09af620c9d',
          hospitalNameAr: 'مجموعة الإسكندرية الطبية',
          hospitalNameEn: 'Alexandria Medical Group',
          titleAr: 'استشاري جراحة الجيوب الأنفية وقاع الجمجمة',
          titleEn: 'Consultant Sinus & ENT Surgery',
          fee: 350,
          rating: 4.9,
          reviewsCount: 155,
          clinicRoom: 'عيادة 318 • الطابق الثالث',
          nextAvailableSlot: 'متاح اليوم',
        ),
      ];
    }

    // 5. Dermatology (الجلدية والتناسلية)
    if (combined.contains('جلدية') ||
        combined.contains('جلديه') ||
        combined.contains('جلد') ||
        combined.contains('حبوب') ||
        combined.contains('حساسية') ||
        combined.contains('حساسيه') ||
        combined.contains('حكة') ||
        combined.contains('هرش') ||
        combined.contains('طفح') ||
        combined.contains('skin') ||
        combined.contains('derma')) {
      return const [
        RecommendedDoctorInfo(
          doctorId: '5d014780-1996-471e-90bd-4c8d10ce6462',
          doctorNameAr: 'د. تامر كامل',
          doctorNameEn: 'Dr. Tamer Kamel',
          departmentAr: 'الجلدية والتناسلية',
          departmentEn: 'Dermatology',
          hospitalId: 'c8764ef1-ea3e-4047-a4fb-86b11ba7a619',
          hospitalNameAr: 'مستشفى الشفاء الدولي',
          hospitalNameEn: 'Al-Shifa International Hospital',
          titleAr: 'استشاري الأمراض الجلدية والعلاج الضوئي',
          titleEn: 'Consultant Dermatologist',
          fee: 350,
          rating: 4.9,
          reviewsCount: 215,
          clinicRoom: 'عيادة 115 • الطابق الأول',
          nextAvailableSlot: 'متاح اليوم',
        ),
        RecommendedDoctorInfo(
          doctorId: '2e0555fc-35ce-4024-bee9-964d52610a50',
          doctorNameAr: 'د. مصطفى البنا',
          doctorNameEn: 'Dr. Mostafa El-Banna',
          departmentAr: 'الجلدية والتناسلية',
          departmentEn: 'Dermatology',
          hospitalId: '04b71790-9cbb-4698-b8ba-e4f88a54e0ed',
          hospitalNameAr: 'مستشفى الجيزة التخصصي',
          hospitalNameEn: 'Giza Specialist Hospital',
          titleAr: 'استشاري الجلدية والتجميل والليزر',
          titleEn: 'Consultant Dermatology & Laser',
          fee: 350,
          rating: 4.8,
          reviewsCount: 180,
          clinicRoom: 'عيادة 208 • الطابق الثاني',
          nextAvailableSlot: 'متاح اليوم',
        ),
        RecommendedDoctorInfo(
          doctorId: 'b954636f-0eac-4393-8659-e9fcecedd8ab',
          doctorNameAr: 'د. سارة منصور',
          doctorNameEn: 'Dr. Sarah Mansour',
          departmentAr: 'الجلدية والتناسلية',
          departmentEn: 'Dermatology',
          hospitalId: 'a36d7ab1-4406-4aa9-896b-2e09af620c9d',
          hospitalNameAr: 'مجموعة الإسكندرية الطبية',
          hospitalNameEn: 'Alexandria Medical Group',
          titleAr: 'استشاري علاج الحساسية والأمراض الجلدية',
          titleEn: 'Consultant Dermatology & Allergy',
          fee: 350,
          rating: 4.9,
          reviewsCount: 160,
          clinicRoom: 'عيادة 302 • الطابق الثالث',
          nextAvailableSlot: 'متاح اليوم',
        ),
      ];
    }

    // 6. Ophthalmology (العيون)
    if (combined.contains('عين') ||
        combined.contains('عيني') ||
        combined.contains('عيون') ||
        combined.contains('نظر') ||
        combined.contains('رؤية') ||
        combined.contains('تشوش') ||
        combined.contains('قرنية') ||
        combined.contains('eye') ||
        combined.contains('opth')) {
      return const [
        RecommendedDoctorInfo(
          doctorId: '06f068f2-8d0b-4b93-928e-95c4154cb105',
          doctorNameAr: 'د. نور كامل',
          doctorNameEn: 'Dr. Nour Kamel',
          departmentAr: 'طب وجراحة العيون',
          departmentEn: 'Ophthalmology',
          hospitalId: 'c8764ef1-ea3e-4047-a4fb-86b11ba7a619',
          hospitalNameAr: 'مستشفى الشفاء الدولي',
          hospitalNameEn: 'Al-Shifa International Hospital',
          titleAr: 'استشاري طب وجراحة العيون وتصحيح الإبصار',
          titleEn: 'Consultant Ophthalmologist & LASIK',
          fee: 350,
          rating: 4.9,
          reviewsCount: 210,
          clinicRoom: 'عيادة 105 • مركز العيون التخصصي',
          nextAvailableSlot: 'متاح اليوم',
        ),
        RecommendedDoctorInfo(
          doctorId: '02cbd2fb-9e99-4efa-ad08-c09fe6a80ade',
          doctorNameAr: 'د. رانيا صبحي',
          doctorNameEn: 'Dr. Rania Sobhy',
          departmentAr: 'طب وجراحة العيون',
          departmentEn: 'Ophthalmology',
          hospitalId: '04b71790-9cbb-4698-b8ba-e4f88a54e0ed',
          hospitalNameAr: 'مستشفى الجيزة التخصصي',
          hospitalNameEn: 'Giza Specialist Hospital',
          titleAr: 'استشاري المياه البيضاء والقرنية',
          titleEn: 'Consultant Cataract & Cornea Surgeon',
          fee: 350,
          rating: 4.8,
          reviewsCount: 180,
          clinicRoom: 'عيادة 201 • الطابق الثاني',
          nextAvailableSlot: 'متاح اليوم',
        ),
        RecommendedDoctorInfo(
          doctorId: '9928bc58-82d3-434f-aecb-3e838d63b2b9',
          doctorNameAr: 'د. رانيا كامل',
          doctorNameEn: 'Dr. Rania Kamel',
          departmentAr: 'طب وجراحة العيون',
          departmentEn: 'Ophthalmology',
          hospitalId: '8048011a-e463-4c29-98aa-ecccf63e75b8',
          hospitalNameAr: 'مستشفى القاهرة العام',
          hospitalNameEn: 'Cairo General Hospital',
          titleAr: 'استشاري جراحات العيون والشبكية',
          titleEn: 'Consultant Vitreoretinal Surgeon',
          fee: 350,
          rating: 4.9,
          reviewsCount: 165,
          clinicRoom: 'عيادة 112 • الطابق الأول',
          nextAvailableSlot: 'متاح اليوم',
        ),
      ];
    }

    // 7. Pediatrics (طب الأطفال)
    if (combined.contains('طفل') ||
        combined.contains('أطفال') ||
        combined.contains('اطفال') ||
        combined.contains('رضيع') ||
        combined.contains('بيبي') ||
        combined.contains('ابني') ||
        combined.contains('بنتي') ||
        combined.contains('child') ||
        combined.contains('pediatric')) {
      return const [
        RecommendedDoctorInfo(
          doctorId: '494fea80-708e-4ab4-9fa4-c07546f567a1',
          doctorNameAr: 'د. شريف كامل',
          doctorNameEn: 'Dr. Sherif Kamel',
          departmentAr: 'طب الأطفال وحديثي الولادة',
          departmentEn: 'Pediatrics',
          hospitalId: 'c8764ef1-ea3e-4047-a4fb-86b11ba7a619',
          hospitalNameAr: 'مستشفى الشفاء الدولي',
          hospitalNameEn: 'Al-Shifa International Hospital',
          titleAr: 'استشاري طب الأطفال وحديثي الولادة',
          titleEn: 'Consultant Pediatrician',
          fee: 350,
          rating: 4.9,
          reviewsCount: 230,
          clinicRoom: 'عيادة 102 • جناح الأطفال',
          nextAvailableSlot: 'متاح اليوم',
        ),
        RecommendedDoctorInfo(
          doctorId: '217cf6b7-1378-4177-8faf-11a0371c11a4',
          doctorNameAr: 'د. عمرو البنا',
          doctorNameEn: 'Dr. Amr El-Banna',
          departmentAr: 'طب الأطفال وحديثي الولادة',
          departmentEn: 'Pediatrics',
          hospitalId: '04b71790-9cbb-4698-b8ba-e4f88a54e0ed',
          hospitalNameAr: 'مستشفى الجيزة التخصصي',
          hospitalNameEn: 'Giza Specialist Hospital',
          titleAr: 'استشاري الأطفال والمناعة والنمو',
          titleEn: 'Consultant Pediatrician',
          fee: 350,
          rating: 4.8,
          reviewsCount: 190,
          clinicRoom: 'عيادة 203 • جناح الأطفال',
          nextAvailableSlot: 'متاح اليوم',
        ),
        RecommendedDoctorInfo(
          doctorId: '9dd207b4-f9c3-4d62-98b6-84c989b0d600',
          doctorNameAr: 'د. ندى كامل',
          doctorNameEn: 'Dr. Nada Kamel',
          departmentAr: 'طب الأطفال وحديثي الولادة',
          departmentEn: 'Pediatrics',
          hospitalId: '8048011a-e463-4c29-98aa-ecccf63e75b8',
          hospitalNameAr: 'مستشفى القاهرة العام',
          hospitalNameEn: 'Cairo General Hospital',
          titleAr: 'استشاري الرعاية الحرجة للأطفال',
          titleEn: 'Consultant Pediatric Intensive Care',
          fee: 350,
          rating: 4.9,
          reviewsCount: 175,
          clinicRoom: 'عيادة 109 • الطابق الأول',
          nextAvailableSlot: 'متاح اليوم',
        ),
      ];
    }

    // 8. General Medicine (الباطنة العامة والجهاز الهضمي والحرارة والمغص)
    return const [
      RecommendedDoctorInfo(
        doctorId: '9d539332-9682-4410-b995-47d6b20abaa9',
        doctorNameAr: 'د. سلمى كامل',
        doctorNameEn: 'Dr. Salma Kamel',
        departmentAr: 'الباطنة العامة',
        departmentEn: 'General Medicine',
        hospitalId: 'c8764ef1-ea3e-4047-a4fb-86b11ba7a619',
        hospitalNameAr: 'مستشفى الشفاء الدولي',
        hospitalNameEn: 'Al-Shifa International Hospital',
        titleAr: 'استشاري الباطنة العامة والجهاز الهضمي',
        titleEn: 'Consultant Internal Medicine & Gastroenterology',
        fee: 350,
        rating: 4.9,
        reviewsCount: 225,
        clinicRoom: 'عيادة 204 • الطابق الثاني',
        nextAvailableSlot: 'متاح اليوم',
      ),
      RecommendedDoctorInfo(
        doctorId: '7656ebf2-c66e-4f20-8547-8a7176d54326',
        doctorNameAr: 'د. إبراهيم فوزي',
        doctorNameEn: 'Dr. Ibrahim Fawzy',
        departmentAr: 'الباطنة العامة',
        departmentEn: 'General Medicine',
        hospitalId: '8048011a-e463-4c29-98aa-ecccf63e75b8',
        hospitalNameAr: 'مستشفى القاهرة العام',
        hospitalNameEn: 'Cairo General Hospital',
        titleAr: 'استشاري الباطنة وأمراض الكبد والمناعة',
        titleEn: 'Consultant Internal Medicine & Hepatology',
        fee: 350,
        rating: 4.8,
        reviewsCount: 180,
        clinicRoom: 'عيادة 116 • الطابق الأول',
        nextAvailableSlot: 'متاح اليوم',
      ),
      RecommendedDoctorInfo(
        doctorId: '8eba83d3-79f5-458c-9edd-cd27acce3d7f',
        doctorNameAr: 'د. فريدة صبحي',
        doctorNameEn: 'Dr. Farida Sobhy',
        departmentAr: 'الباطنة العامة',
        departmentEn: 'General Medicine',
        hospitalId: '04b71790-9cbb-4698-b8ba-e4f88a54e0ed',
        hospitalNameAr: 'مستشفى الجيزة التخصصي',
        hospitalNameEn: 'Giza Specialist Hospital',
        titleAr: 'استشاري الباطنة العامة والسكر والغدد',
        titleEn: 'Consultant Internal Medicine & Endocrinology',
        fee: 350,
        rating: 4.9,
        reviewsCount: 195,
        clinicRoom: 'عيادة 210 • الطابق الثاني',
        nextAvailableSlot: 'متاح اليوم',
      ),
    ];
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
