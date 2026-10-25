const { P, t, tLeft, tMid, icon, pill, btn, metric, qrDemo, desktopBoard } = require('./mockup_lib');
const { dHead, dCard, dKpi, dTable, dNote } = require('./mockup_desktop_ui');
const U = require('./mockup_ui');

const PATIENT_NAV = [
  { label: 'الرئيسية', icon: 'home' },
  { label: 'الأطباء', icon: 'users' },
  { label: 'مواعيدي', icon: 'calendar' },
  { label: 'المساعد', icon: 'bot' },
];
const DOCTOR_NAV = [
  { label: 'عيادتي', icon: 'home' },
  { label: 'الطابور', icon: 'list' },
  { label: 'جدولي', icon: 'calendar' },
  { label: 'AI', icon: 'bot' },
];
const REC_NAV = [
  { label: 'الاستقبال', icon: 'home' },
  { label: 'الطابور', icon: 'list' },
  { label: 'حجز', icon: 'calendar' },
  { label: 'AI', icon: 'bot' },
];

function patientHome(pal, def) {
  return `
    ${dHead(pal, 'لوحة المريض', 'Sara Ahmed • Giza Specialist Hospital', { badge: 'مريض معتمد', badgeW: 108 })}
    ${dCard(pal, 0, 64, 320, 212)}
    <rect x="0" y="64" width="320" height="80" rx="16" fill="url(#${def}-hero)"/>
    ${t(304, 94, 'بطاقة الحضور الذكية', { size: 12, color: '#FFFFFF', weight: 820 })}
    ${t(304, 112, 'تُولَّد من الخادم عند الفتح', { size: 8.2, color: 'rgba(255,255,255,.76)' })}
    ${qrDemo(pal, 18, 90, 112)}
    ${t(304, 152, 'Sara Ahmed', { size: 10, color: '#FFFFFF', weight: 750 })}
    ${t(304, 168, 'PO-••••••••', { size: 9, color: 'rgba(255,255,255,.8)' })}
    ${t(16, 240, 'غير قابل للمسح في العرض التصميمي', { size: 8, color: pal.muted })}
    ${dCard(pal, 336, 64, 410, 212, 'الموعد القادم', 'بيانات حقيقية من /appointments')}
    ${t(730, 132, 'Dr. Aya El-Banna', { size: 15, color: pal.text, weight: 850 })}
    ${t(730, 152, 'القلب والأوعية الدموية • Giza Specialist', { size: 9, color: pal.sub })}
    ${pill(606, 164, 124, 24, 'جمع 23 أكت • 1:00 م', pal, { bg: pal.tealSoft, fg: pal.teal, size: 8 })}
    ${btn(352, 216, 108, 34, 'عرض التفاصيل', pal, { kind: 'ghost', def, size: 9 })}
    ${btn(472, 216, 108, 34, 'عرض QR', pal, { kind: 'primary', def, size: 9 })}
    ${t(730, 204, 'الوصول قبل 15 دقيقة من الموعد', { size: 8.4, color: pal.muted })}
    ${dCard(pal, 0, 292, 320, 104, 'إجراءات سريعة')}
    ${[['calendar', 'احجز موعداً'], ['users', 'دليل الأطباء'], ['list', 'مواعيدي'], ['bot', 'اسأل المساعد']].map(([ic, label], i) => {
      const x = 16 + (i % 2) * 148;
      const y = 334 + Math.floor(i / 2) * 28;
      return `${icon(ic, x + 138, y, 14, i % 2 ? pal.blue : pal.teal)}${t(x + 130, y + 10, label, { size: 8.8, color: pal.text, weight: 650 })}`;
    }).join('')}
    ${dCard(pal, 336, 292, 410, 104, 'طابور اليوم', 'الحالة الفعلية من /queues')}
    ${pill(352, 332, 98, 24, 'غير مسجَّل', pal, { bg: pal.amberSoft, fg: pal.amber, size: 8 })}
    ${t(730, 360, 'سجّل وصولك من الاستقبال لمعرفة دورك ووقت الانتظار.', { size: 8.8, color: pal.sub })}
    ${btn(352, 368, 120, 28, 'فتح الطابور', pal, { kind: 'ghost', def, size: 8.8 })}
    ${dTable(pal, 0, 412, 746, ['الطبيب', 'التخصص', 'المستشفى', 'الحالة', ''], [
      ['Dr. Aya El-Banna', 'القلب', 'Giza Specialist', 'متاح', 'حجز'],
      ['Dr. Youssef El-Sherif', 'القلب', 'Al-Shifa', 'متاح', 'حجز'],
      ['Dr. Salma Kamel', 'طب الأسرة', 'Al-Shifa', 'متاح', 'حجز'],
    ], [210, 150, 170, 90, 70], { rowH: 30, title: 'أطباء متاحون — كل المستشفيات' })}
  `;
}

function patientBooking(pal, def) {
  return `
    ${dHead(pal, 'مراجعة الحجز وتأكيده', 'الخطوة 2 من 2 • بيانات محجوزة من الخادم', { badge: 'Giza Specialist', badgeW: 112 })}
    ${dCard(pal, 0, 64, 450, 366, 'ملخص الحجز', 'راجع كل التفاصيل قبل التأكيد')}
    ${U.infoRow(pal, 16, 112, 418, 'المستشفى', 'Giza Specialist Hospital', { iconName: 'building', h: 42 })}
    ${U.infoRow(pal, 16, 162, 418, 'القسم', 'القلب والأوعية الدموية', { iconName: 'heart', h: 42 })}
    ${U.infoRow(pal, 16, 212, 418, 'الطبيب', 'Dr. Aya El-Banna', { iconName: 'user', h: 42 })}
    ${U.infoRow(pal, 16, 262, 418, 'التاريخ', 'جمع 23 أكتوبر 2026', { iconName: 'calendar', h: 42 })}
    ${U.infoRow(pal, 16, 312, 418, 'الوقت', '1:00 م — 1:25 م', { iconName: 'clock', h: 42 })}
    ${dNote(pal, 16, 368, 418, 'الحجز يستهلك وقتاً حقيقياً في جدول الطبيب فور التأكيد.', { h: 42, color: pal.amber, iconName: 'alert' })}
    ${dCard(pal, 470, 64, 276, 132, 'الخصوصية والسلامة')}
    ${dNote(pal, 486, 108, 244, 'لا مدفوعات داخل التطبيق — الدفع في المستشفى.', { h: 46, color: pal.teal, iconName: 'shield' })}
    ${dNote(pal, 486, 162, 244, 'يمكن الإلغاء لاحقاً من شاشة مواعيدي.', { h: 38, color: pal.blue, iconName: 'calendar' })}
    ${btn(470, 214, 276, 48, 'تأكيد الحجز', pal, { kind: 'primary', def, size: 12.5 })}
    ${btn(470, 274, 276, 40, 'تعديل الاختيار', pal, { kind: 'ghost', def, size: 10 })}
    ${dNote(pal, 470, 326, 276, 'زر التأكيد داخل مساحة العمل — لا شريط عائم يغطيه.', { h: 52, color: pal.green, iconName: 'check' })}
    ${dCard(pal, 470, 392, 276, 84, 'ملاحظة تصميم')}
    ${t(730, 430, 'نفس منطق الخطوتين على الهاتف', { size: 8.6, color: pal.sub })}
    ${t(730, 448, 'مع مساحة آمنة أعلى الشريط العائم', { size: 8.6, color: pal.sub })}
  `;
}

function doctorConsole(pal, def) {
  return `
    ${dHead(pal, 'عيادة الطبيب', 'د. آية البنّا • القلب • Giza Specialist', { badge: 'نطاق العيادة', badgeW: 94 })}
    ${dKpi(pal, 0, 64, 240, 72, { label: 'في الانتظار', value: '3', sub: 'مرضى', iconName: 'users', color: pal.amber })}
    ${dKpi(pal, 253, 64, 240, 72, { label: 'المريض الحالي', value: '1', sub: 'في الخدمة', iconName: 'user', color: pal.teal })}
    ${dKpi(pal, 506, 64, 240, 72, { label: 'مكتمل اليوم', value: '7', sub: 'زيارات', iconName: 'check', color: pal.green })}
    ${dCard(pal, 0, 152, 360, 224, 'المريض الحالي')}
    <circle cx="318" cy="200" r="24" fill="url(#${def}-teal)"/>
    ${tMid(318, 206, 'S', { size: 17, color: '#FFFFFF', weight: 850 })}
    ${t(282, 192, 'Sara Ahmed', { size: 14, color: pal.text, weight: 820 })}
    ${t(282, 212, 'موعد 10:00 • متابعة ضغط الدم', { size: 8.8, color: pal.sub })}
    ${U.infoRow(pal, 16, 232, 328, 'الطبيب', 'Dr. Aya El-Banna • القلب', { h: 38 })}
    ${U.infoRow(pal, 16, 276, 328, 'المستشفى', 'Giza Specialist Hospital', { h: 38 })}
    ${btn(234, 330, 110, 32, 'ابدأ الخدمة', pal, { kind: 'primary', def, size: 8.8 })}
    ${btn(128, 330, 96, 32, 'إنهاء', pal, { kind: 'ghost', def, size: 8.8 })}
    ${btn(16, 330, 102, 32, 'تخطّي', pal, { kind: 'ghost', def, size: 8.8 })}
    ${dCard(pal, 376, 152, 370, 224, 'في الانتظار الآن', 'مفلتر على الطبيب')}
    ${U.personRow(pal, 392, 200, 338, 48, { name: 'Mohammed Ali', sub: '10:25 • متابعة', pillLabel: 'منتظر', pillColor: pal.amber })}
    ${U.personRow(pal, 392, 254, 338, 48, { name: 'Fatima Zahra', sub: '10:50 • أول زيارة', pillLabel: 'منتظر', pillColor: pal.amber })}
    ${U.personRow(pal, 392, 308, 338, 48, { name: 'Yousef Kareem', sub: '11:15 • متابعة', pillLabel: 'منتظر', pillColor: pal.amber })}
    ${dTable(pal, 0, 392, 746, ['الموعد', 'المريض', 'النوع', 'الحالة', ''], [
      ['10:00', 'Sara Ahmed', 'متابعة', 'في الخدمة', 'فتح'],
      ['10:25', 'Mohammed Ali', 'متابعة', 'مؤكد', 'بدء'],
      ['10:50', 'Fatima Zahra', 'أول زيارة', 'مؤكد', 'بدء'],
    ], [80, 190, 150, 130, 60], { rowH: 30, title: 'جدول اليوم — عرض سريع' })}
  `;
}

function doctorSchedule(pal, def) {
  return `
    ${dHead(pal, 'جدول اليوم', 'الأربعاء 21 أكتوبر 2026 • 8 مواعيد', { badge: 'عيادة القلب', badgeW: 94 })}
    <rect x="0" y="64" width="746" height="42" rx="12" fill="${pal.card}" stroke="${pal.border}"/>
    ${tMid(373, 90, 'اليوم • 25 دقيقة لكل استشارة • الجدول للعرض فقط', { size: 9.2, color: pal.sub, weight: 650 })}
    ${dTable(pal, 0, 120, 746, ['الوقت', 'المريض', 'نوع الزيارة', 'الحالة', 'إجراء'], [
      ['10:00', 'Sara Ahmed', 'متابعة ضغط الدم', 'في الخدمة', 'فتح'],
      ['10:25', 'Mohammed Ali', 'متابعة', 'مؤكد', 'فتح'],
      ['10:50', 'Fatima Zahra', 'أول زيارة', 'مؤكد', 'فتح'],
      ['11:15', 'Yousef Kareem', 'متابعة', 'مؤكد', 'فتح'],
      ['11:40', 'Noor Abdullah', 'استشارة', 'مؤكد', 'فتح'],
      ['12:05', 'Khalid Saad', 'متابعة', 'مؤكد', 'فتح'],
      ['12:30', 'Hana Mostafa', 'أول زيارة', 'مؤكد', 'فتح'],
    ], [90, 190, 180, 140, 70], { rowH: 38, title: 'مواعيد العيادة' })}
    ${dNote(pal, 0, 438, 746, 'الحجز والتعديل من الاستقبال أو المريض؛ الطبيب يبدأ/ينهي الخدمة فقط.', { h: 44, color: pal.blue, iconName: 'shield' })}
    ${dNote(pal, 0, 490, 746, 'كل صف من /appointments?doctor_id=... — لا مواعيد مُنشأة في الواجهة.', { h: 38, color: pal.teal, iconName: 'calendar' })}
  `;
}

function receptionDesk(pal, def) {
  return `
    ${dHead(pal, 'مكتب الاستقبال', 'Hazem Nabil • Giza Specialist Hospital', { badge: 'Giza Specialist', badgeW: 112 })}
    ${dKpi(pal, 0, 64, 176, 72, { label: 'مواعيد اليوم', value: '18', sub: 'من الخادم', iconName: 'calendar', color: pal.blue })}
    ${dKpi(pal, 190, 64, 176, 72, { label: 'تم الوصول', value: '7', sub: 'مريض', iconName: 'check', color: pal.green })}
    ${dKpi(pal, 380, 64, 176, 72, { label: 'في الانتظار', value: '5', sub: 'الآن', iconName: 'users', color: pal.amber })}
    ${dKpi(pal, 570, 64, 176, 72, { label: 'في الخدمة', value: '2', sub: 'عيادات', iconName: 'heart', color: pal.teal })}
    ${dTable(pal, 0, 152, 470, ['الوقت', 'المريض', 'الطبيب', 'الحالة', ''], [
      ['10:00', 'Sara Ahmed', 'Dr. Aya', 'وصل', 'تفاصيل'],
      ['10:25', 'Mohammed Ali', 'Dr. Aya', 'مؤكد', 'تسجيل'],
      ['10:50', 'Fatima Zahra', 'Dr. Aya', 'مؤكد', 'تسجيل'],
      ['11:15', 'Yousef Kareem', 'Dr. Salma', 'مؤكد', 'تسجيل'],
      ['11:40', 'Noor Abdullah', 'Dr. Hassan', 'مؤكد', 'تسجيل'],
    ], [70, 140, 100, 90, 70], { rowH: 38, title: 'مواعيد اليوم' })}
    ${dCard(pal, 486, 152, 260, 100, 'إجراءات سريعة')}
    ${btn(502, 188, 228, 38, 'مسح QR لتسجيل الوصول', pal, { kind: 'primary', def, size: 9.5 })}
    ${btn(502, 232, 228, 34, 'تسجيل وصول يدوي', pal, { kind: 'ghost', def, size: 9.2 })}
    ${dCard(pal, 486, 266, 260, 158, 'طابور اليوم', 'مباشر من /queues')}
    ${t(730, 316, '5 في الانتظار • 2 في الخدمة', { size: 9, color: pal.sub })}
    ${t(730, 336, 'متوسط الانتظار 12 دقيقة', { size: 9, color: pal.sub })}
    ${btn(502, 352, 228, 34, 'فتح الطابور', pal, { kind: 'ghost', def, size: 9.2 })}
    ${dNote(pal, 0, 438, 746, 'لا أسماء أو تذاكر وهمية: كل صف مرتبط بموعد حقيقي، وتسجيل الوصول يضيفه للطابور.', { h: 44, color: pal.teal, iconName: 'shield' })}
    ${dNote(pal, 0, 490, 746, 'الاستقبال يحجز باسم المريض المحدد فقط — لا حجز باسم الموظف.', { h: 38, color: pal.amber, iconName: 'alert' })}
  `;
}

function receptionCheckin(pal, def) {
  return `
    ${dHead(pal, 'تسجيل وصول مريض', 'امسح رمز الحضور أو ابحث برقم الهاتف', { badge: 'مكتب الاستقبال', badgeW: 104 })}
    ${dCard(pal, 0, 64, 330, 320, 'ماسح QR')}
    <rect x="48" y="108" width="234" height="180" rx="16" fill="${pal.card2}" stroke="${pal.border2}"/>
    <path d="M68 132h-10v-10M262 132h10v10M68 264h-10v10M262 264h10v-10" stroke="${pal.teal}" stroke-width="3" fill="none" stroke-linecap="round"/>
    ${qrDemo(pal, 104, 124, 122)}
    ${tMid(165, 318, 'كاميرا الجهاز — لا مسح تجريبي', { size: 8.4, color: pal.sub })}
    ${U.fieldBox(pal, 0, 400, 330, 42, 'أو ابحث برقم الحضور / الهاتف', 'search', 'PO-XXXX أو +20...')}
    ${dCard(pal, 350, 64, 396, 210, 'بيانات الموعد')}
    ${pill(368, 106, 92, 24, 'موعد اليوم', pal, { bg: pal.greenSoft, fg: pal.green, size: 8 })}
    ${t(730, 136, 'Sara Ahmed', { size: 14, color: pal.text, weight: 820 })}
    ${t(730, 156, 'Dr. Aya El-Banna • القلب', { size: 9, color: pal.sub })}
    ${U.infoRow(pal, 366, 174, 364, 'الموعد', '1:00 م • Giza Specialist Hospital', { h: 38 })}
    ${U.infoRow(pal, 366, 218, 364, 'رقم الحضور', 'PO-••••••••', { h: 38 })}
    ${btn(350, 292, 396, 46, 'تأكيد تسجيل الوصول', pal, { kind: 'primary', def, size: 11.5 })}
    ${dNote(pal, 350, 354, 396, 'يبحث في مواعيد اليوم فقط — لا يمكن تسجيل وصول لموعد غير موجود.', { h: 46, color: pal.amber, iconName: 'alert' })}
    ${dNote(pal, 350, 410, 396, 'تسجيل الوصول يضيف المريض إلى طابور القسم الحقيقي.', { h: 42, color: pal.teal, iconName: 'list' })}
    ${dNote(pal, 0, 464, 746, 'الاستقبال لا يرى مواعيد مستشفى آخر — النطاق من جلسة الموظف.', { h: 42, color: pal.blue, iconName: 'shield' })}
    ${t(746, 532, 'كل الإجراءات مسجلة في Audit log', { size: 8, color: pal.muted })}
  `;
}

function run() {
  ['light', 'dark'].forEach((theme) => {
    desktopBoard({
      file: `desktop_01_patient_${theme}.svg`,
      title: 'سطح مكتب المريض',
      subtitle: 'Patient desktop — dashboard and two-step booking review',
      theme,
      roleNote: 'المريض: حجز من كل المستشفيات، مراجعة قبل التأكيد، وبطاقة QR لا تُعرض إلا عند الطلب.',
      screens: [
        { caption: 'لوحة المريض — Desktop', role: 'مريض', nav: PATIENT_NAV, navActive: 0, body: patientHome },
        { caption: 'مراجعة الحجز — Desktop', role: 'مريض', nav: PATIENT_NAV, navActive: 1, body: patientBooking },
      ],
    });
    desktopBoard({
      file: `desktop_02_doctor_${theme}.svg`,
      title: 'سطح مكتب الطبيب',
      subtitle: 'Doctor desktop — clinic console and full-day schedule',
      theme,
      roleNote: 'الطبيب: طابور مفلتر على عيادته، بدء/إنهاء الخدمة فقط، والجدول للعرض دون حجز.',
      screens: [
        { caption: 'عيادة الطبيب — Desktop', role: 'طبيب', nav: DOCTOR_NAV, navActive: 0, body: doctorConsole },
        { caption: 'جدول اليوم — Desktop', role: 'طبيب', nav: DOCTOR_NAV, navActive: 2, body: doctorSchedule },
      ],
    });
    desktopBoard({
      file: `desktop_03_reception_${theme}.svg`,
      title: 'سطح مكتب الاستقبال',
      subtitle: 'Reception desktop — arrivals board and QR check-in',
      theme,
      roleNote: 'الاستقبال: كل الوصول والمواعيد في مستشفى الموظف، وتسجيل الوصول مرتبط بموعد حقيقي.',
      screens: [
        { caption: 'مكتب الاستقبال — Desktop', role: 'استقبال', nav: REC_NAV, navActive: 0, body: receptionDesk },
        { caption: 'تسجيل الوصول — Desktop', role: 'استقبال', nav: REC_NAV, navActive: 1, body: receptionCheckin },
      ],
    });
  });
}

module.exports = { run };
