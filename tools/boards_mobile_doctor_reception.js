const { P, t, tLeft, tMid, icon, card, pill, btn, metric, qrDemo, mobileBoard } = require('./mockup_lib');
const U = require('./mockup_ui');

const DOC_NAV = [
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

function docConsole(pal, def) {
  return `
    ${U.head(pal, 'عيادة الطبيب', 'د. آية البنّا • القلب • Giza Specialist', { badge: 'Giza Specialist', badgeW: 112 })}
    ${metric(pal, 19, 140, 103, 74, { label: 'في الانتظار', value: '3', sub: 'من الخادم', iconName: 'users', color: pal.amber })}
    ${metric(pal, 130, 140, 103, 74, { label: 'المريض الحالي', value: '1', sub: 'في الخدمة', iconName: 'user', color: pal.teal })}
    ${metric(pal, 241, 140, 103, 74, { label: 'مكتمل اليوم', value: '7', sub: 'زيارات', iconName: 'check', color: pal.green })}
    <rect x="16" y="228" width="328" height="158" rx="20" fill="${pal.card}" stroke="${pal.border}"/>
    ${pill(240, 242, 92, 22, 'المريض الحالي', pal, { bg: pal.tealSoft, fg: pal.teal, size: 7.8 })}
    <circle cx="314" cy="284" r="22" fill="url(#${def}-teal)"/>
    ${tMid(314, 290, 'S', { size: 16, color: '#FFFFFF', weight: 850 })}
    ${t(282, 278, 'Sara Ahmed', { size: 12, color: pal.text, weight: 820 })}
    ${t(282, 296, 'موعد 10:00 ص • PO-••••', { size: 8.4, color: pal.sub })}
    ${U.infoRow(pal, 28, 316, 304, 'سبب الزيارة', 'متابعة ضغط الدم', { h: 34 })}
    ${btn(216, 356, 116, 30, 'ابدأ الخدمة', pal, { kind: 'primary', def, size: 9 })}
    ${btn(118, 356, 90, 30, 'إنهاء', pal, { kind: 'ghost', def, size: 9 })}
    ${btn(28, 356, 82, 30, 'تخطّي', pal, { kind: 'ghost', def, size: 9 })}
    ${btn(16, 400, 328, 42, 'نادِ المريض التالي', pal, { kind: 'primary', def, size: 11.5 })}
    ${U.sectionLabel(pal, 464, 'في الانتظار الآن', 'عرض الطابور')}
    ${U.personRow(pal, 16, 474, 328, 50, { name: 'Mohammed Ali', sub: '10:25 ص • متابعة', pillLabel: 'منتظر', pillColor: pal.amber })}
    ${U.personRow(pal, 16, 530, 328, 50, { name: 'Fatima Zahra', sub: '10:50 ص • أول زيارة', pillLabel: 'منتظر', pillColor: pal.amber })}
    ${U.scopeNote(pal, 16, 596, 328, 'الطابور مفلتر على طبيبك من /queues — لا يظهر مرضى أطباء آخرين.', { h: 46, color: pal.teal, iconName: 'shield' })}
    ${U.demoPill(pal, 16, 650)}
  `;
}

function docSchedule(pal, def) {
  return `
    ${U.head(pal, 'جدول اليوم', 'الأربعاء 21 أكتوبر 2026', { badge: 'عيادة القلب', badgeW: 96 })}
    <rect x="16" y="140" width="328" height="42" rx="13" fill="${pal.card}" stroke="${pal.border}"/>
    ${tMid(180, 166, 'اليوم • 8 مواعيد • 25 دقيقة لكل استشارة', { size: 9.2, color: pal.sub, weight: 650 })}
    ${U.appointmentRow(pal, 16, 196, 328, 86, { time: '10:00', title: 'Sara Ahmed', meta: 'متابعة ضغط الدم • مؤكد', status: 'في الخدمة', statusColor: pal.teal, actionLabel: 'فتح' })}
    ${U.appointmentRow(pal, 16, 290, 328, 86, { time: '10:25', title: 'Mohammed Ali', meta: 'متابعة • مؤكد', status: 'مؤكد', statusColor: pal.green })}
    ${U.appointmentRow(pal, 16, 384, 328, 86, { time: '10:50', title: 'Fatima Zahra', meta: 'أول زيارة • مؤكد', status: 'مؤكد', statusColor: pal.green })}
    ${U.appointmentRow(pal, 16, 478, 328, 86, { time: '11:15', title: 'Yousef Kareem', meta: 'متابعة • مؤكد', status: 'مؤكد', statusColor: pal.green })}
    ${U.appointmentRow(pal, 16, 572, 328, 86, { time: '11:40', title: 'Noor Abdullah', meta: 'استشارة • مؤكد', status: 'مؤكد', statusColor: pal.green })}
    ${tMid(180, 674, 'الجدول للعرض فقط — الحجز وتعديل المواعيد عبر الاستقبال', { size: 8, color: pal.muted })}
  `;
}

function docQueue(pal, def) {
  return `
    ${U.head(pal, 'طابور العيادة', 'مفلتر تلقائياً على طبيبك • Giza Specialist', { badge: 'مباشر', badgeW: 72 })}
    ${metric(pal, 19, 140, 158, 70, { label: 'في الانتظار', value: '3', sub: 'مرضى', iconName: 'users', color: pal.amber })}
    ${metric(pal, 186, 140, 158, 70, { label: 'أطول انتظار', value: '14 د', sub: 'الآن', iconName: 'clock', color: pal.purple })}
    <rect x="16" y="226" width="328" height="120" rx="20" fill="${pal.card}" stroke="${pal.border}"/>
    ${t(330, 252, 'المريض الحالي', { size: 10, color: pal.teal, weight: 750 })}
    ${t(330, 274, 'Sara Ahmed', { size: 12, color: pal.text, weight: 800 })}
    ${t(330, 292, 'دخلت 10:02 ص • مضى 8 دقائق', { size: 8.4, color: pal.sub })}
    ${btn(28, 310, 100, 28, 'إنهاء', pal, { kind: 'primary', def, size: 9 })}
    ${btn(136, 310, 100, 28, 'تخطّي', pal, { kind: 'ghost', def, size: 9 })}
    ${U.sectionLabel(pal, 378, 'قائمة الانتظار')}
    ${U.personRow(pal, 16, 388, 328, 54, { name: 'Mohammed Ali', sub: '10:25 • متابعة', pillLabel: 'منتظر', pillColor: pal.amber })}
    ${U.personRow(pal, 16, 450, 328, 54, { name: 'Fatima Zahra', sub: '10:50 • أول زيارة', pillLabel: 'منتظر', pillColor: pal.amber })}
    ${U.personRow(pal, 16, 512, 328, 54, { name: 'Yousef Kareem', sub: '11:15 • متابعة', pillLabel: 'منتظر', pillColor: pal.amber })}
    ${btn(16, 620, 328, 44, 'نادِ التالي', pal, { kind: 'primary', def, size: 12 })}
    ${tMid(180, 680, 'كل التحديثات تُرسل إلى الخادم وتظهر لباقي الفريق', { size: 8, color: pal.muted })}
  `;
}

function docAi(pal, def) {
  return `
    ${U.head(pal, 'مساعد العيادة', 'نطاق: مستشفى Giza / قسم القلب', { badge: 'نطاق العيادة', badgeW: 96 })}
    ${U.chatBubble(pal, 94, 142, 250, ['كم مريضاً في الانتظار الآن؟', 'وما أطول مدة انتظار؟'], 'user')}
    ${U.chatBubble(pal, 16, 220, 286, ['لديك 3 مرضى في الانتظار.', 'أطول انتظار 14 دقيقة للمريض Mohammed Ali.'], 'assistant')}
    ${U.chatBubble(pal, 94, 304, 250, ['لخّص لي جدول اليوم'], 'user')}
    ${U.chatBubble(pal, 16, 360, 286, ['8 مواعيد اليوم، 1 في الخدمة، 2 مكتمل.', 'الموعد القادم 10:25 — Mohammed Ali.'], 'assistant')}
    ${U.sectionLabel(pal, 456, 'اقتراحات سريعة')}
    ${U.chipRow(pal, 344, 466, ['ملخص الطابور', 'المواعيد القادمة', 'حالات عدم الحضور'], 0, 16, 30)}
    ${btn(16, 512, 328, 38, 'فتح الطابور الكامل', pal, { kind: 'ghost', def, size: 10 })}
    ${U.scopeNote(pal, 16, 564, 328, 'المساعد لا يقدّم تشخيصاً أو وصفة — القرار السريري للطبيب فقط.', { h: 48, color: pal.amber, iconName: 'alert' })}
    ${U.scopeNote(pal, 16, 622, 328, 'لا يرى بيانات مرضى خارج مستشفى/قسم الطبيب.', { h: 44, color: pal.teal, iconName: 'shield' })}
  `;
}

function recDesk(pal, def) {
  return `
    ${U.head(pal, 'مكتب الاستقبال', 'Hazem Nabil • Giza Specialist Hospital', { badge: 'Giza Specialist', badgeW: 112 })}
    ${metric(pal, 19, 140, 158, 68, { label: 'مواعيد اليوم', value: '18', sub: 'من الخادم', iconName: 'calendar', color: pal.blue })}
    ${metric(pal, 186, 140, 158, 68, { label: 'تم تسجيل الوصول', value: '7', sub: 'مريض', iconName: 'check', color: pal.green })}
    ${metric(pal, 19, 216, 158, 68, { label: 'في الانتظار', value: '5', sub: 'الآن', iconName: 'users', color: pal.amber })}
    ${metric(pal, 186, 216, 158, 68, { label: 'في الخدمة', value: '2', sub: 'عيادات', iconName: 'heart', color: pal.teal })}
    ${btn(19, 298, 158, 50, 'مسح QR', pal, { kind: 'primary', def, size: 11, iconName: 'scan' })}
    ${btn(186, 298, 158, 50, 'تسجيل وصول يدوي', pal, { kind: 'ghost', def, size: 10.5 })}
    ${U.sectionLabel(pal, 374, 'مواعيد اليوم')}
    ${U.appointmentRow(pal, 16, 384, 328, 72, { time: '10:00', title: 'Sara Ahmed', meta: 'Dr. Aya El-Banna • القلب', status: 'وصل', statusColor: pal.green, actionLabel: 'تفاصيل' })}
    ${U.appointmentRow(pal, 16, 464, 328, 72, { time: '10:25', title: 'Mohammed Ali', meta: 'Dr. Aya El-Banna • القلب', status: 'مؤكد', statusColor: pal.blue, actionLabel: 'تسجيل' })}
    ${U.appointmentRow(pal, 16, 544, 328, 72, { time: '10:50', title: 'Fatima Zahra', meta: 'Dr. Kareem El-Banna • القلب', status: 'مؤكد', statusColor: pal.blue, actionLabel: 'تسجيل' })}
    ${tMid(180, 650, 'كل الصفوف من /appointments — لا أسماء أو تذاكر وهمية', { size: 8, color: pal.muted })}
  `;
}

function recCheckin(pal, def) {
  return `
    ${U.head(pal, 'تسجيل الوصول', 'امسح رمز الحضور أو أدخل الرقم يدوياً')}
    <rect x="16" y="140" width="328" height="196" rx="22" fill="${pal.card}" stroke="${pal.border}"/>
    <rect x="86" y="158" width="188" height="140" rx="16" fill="${pal.card2}" stroke="${pal.border2}"/>
    <path d="M104 180h-10v-10M276 180h10v10M104 276h-10v10M276 276h10v-10" stroke="${pal.teal}" stroke-width="3" fill="none" stroke-linecap="round"/>
    ${qrDemo(pal, 128, 176, 104)}
    ${tMid(180, 320, 'وجّه الكاميرا إلى QR الخاص بالمريض', { size: 8.6, color: pal.sub })}
    ${U.fieldBox(pal, 16, 352, 328, 44, 'أو ابحث برقم الحضور / الهاتف', 'search', 'PO-XXXX أو +20...')}
    <rect x="16" y="420" width="328" height="124" rx="20" fill="${pal.card}" stroke="${pal.border}"/>
    ${pill(240, 434, 92, 22, 'موعد اليوم', pal, { bg: pal.greenSoft, fg: pal.green, size: 8 })}
    ${t(330, 464, 'Sara Ahmed', { size: 12.5, color: pal.text, weight: 820 })}
    ${t(330, 482, 'Dr. Aya El-Banna • القلب', { size: 8.8, color: pal.sub })}
    ${U.infoRow(pal, 28, 494, 304, 'الموعد', '1:00 م • Giza Specialist', { h: 36 })}
    ${btn(16, 572, 328, 46, 'تأكيد تسجيل الوصول', pal, { kind: 'primary', def, size: 12 })}
    ${tMid(180, 640, 'يبحث في مواعيد اليوم فقط — لا يمكن تسجيل وصول لموعد غير موجود', { size: 8, color: pal.muted })}
    ${U.scopeNote(pal, 16, 658, 328, 'تسجيل الوصول يضيف المريض إلى طابور القسم الحقيقي.', { h: 40, color: pal.teal, iconName: 'list' })}
  `;
}

function recBooking(pal, def) {
  return `
    ${U.head(pal, 'حجز لمريض', 'ابحث عن المريض أولاً — لا حجز مجهول')}
    ${U.fieldBox(pal, 16, 140, 328, 44, null, 'search', 'ابحث بالاسم أو رقم الهاتف')}
    <rect x="16" y="196" width="328" height="64" rx="18" fill="${pal.card}" stroke="${pal.border}"/>
    <circle cx="310" cy="228" r="16" fill="${pal.teal}"/>
    ${tMid(310, 233, 'S', { size: 12, color: '#FFFFFF', weight: 800 })}
    ${t(282, 222, 'Sara Ahmed', { size: 11, color: pal.text, weight: 780 })}
    ${t(282, 238, '+201011111111 • مريض مسجّل', { size: 8, color: pal.sub })}
    ${pill(28, 210, 74, 22, 'محدد', pal, { bg: pal.greenSoft, fg: pal.green, size: 8 })}
    <rect x="16" y="274" width="328" height="46" rx="14" fill="${pal.card2}" stroke="${pal.border}"/>
    ${icon('building', 320, 288, 16, pal.teal)}
    ${t(300, 301, 'Giza Specialist Hospital • القلب', { size: 9.6, color: pal.text, weight: 700 })}
    ${U.sectionLabel(pal, 342, 'الطبيب')}
    ${U.personRow(pal, 16, 350, 328, 46, { name: 'Dr. Aya El-Banna', sub: 'القلب • 25 دقيقة', pillLabel: 'متاح', pillColor: pal.green })}
    ${U.personRow(pal, 16, 402, 328, 46, { name: 'Dr. Kareem El-Banna', sub: 'القلب • 25 دقيقة', pillLabel: 'متاح', pillColor: pal.green })}
    ${U.sectionLabel(pal, 468, 'التاريخ والوقت')}
    ${U.chipRow(pal, 344, 476, ['جمع 23 أكت', 'سبت 24', 'أحد 25'], 0, 16, 38)}
    ${[['1:00 م', true], ['1:25 م', true], ['1:50 م', true], ['2:15 م', false]].map(([label, ok], i) => {
      const x = 344 - (i + 1) * 76 - i * 6;
      return `<rect x="${x}" y="526" width="76" height="34" rx="11" fill="${ok ? (i === 0 ? `url(#${def}-brand)` : pal.card) : pal.card2}" stroke="${ok ? pal.border : 'none'}"/>${tMid(x + 38, 547, label, { size: 9.6, color: ok ? (i === 0 ? '#FFFFFF' : pal.text) : pal.muted, weight: i === 0 ? 800 : 650 })}`;
    }).join('')}
    ${btn(16, 628, 328, 44, 'متابعة للمراجعة', pal, { kind: 'primary', def, size: 12 })}
    ${tMid(180, 686, 'الحجز يتم باسم المريض المحدد — وليس باسم الموظف', { size: 8, color: pal.muted })}
  `;
}

function recQueue(pal, def) {
  return `
    ${U.head(pal, 'طابور اليوم', 'كل أقسام Giza Specialist • مباشر', { badge: 'مباشر', badgeW: 72 })}
    ${metric(pal, 19, 140, 158, 68, { label: 'في الانتظار', value: '5', sub: 'مرضى', iconName: 'users', color: pal.amber })}
    ${metric(pal, 186, 140, 158, 68, { label: 'تم النداء', value: '2', sub: 'الآن', iconName: 'bell', color: pal.blue })}
    ${metric(pal, 19, 216, 158, 68, { label: 'في الخدمة', value: '2', sub: 'عيادات', iconName: 'heart', color: pal.teal })}
    ${metric(pal, 186, 216, 158, 68, { label: 'مكتمل اليوم', value: '7', sub: 'زيارات', iconName: 'check', color: pal.green })}
    ${U.sectionLabel(pal, 304, 'قائمة الانتظار')}
    ${U.personRow(pal, 16, 314, 328, 54, { name: 'Sara Ahmed', sub: 'القلب • Dr. Aya • 10:00', pillLabel: 'في الخدمة', pillColor: pal.teal })}
    ${U.personRow(pal, 16, 376, 328, 54, { name: 'Mohammed Ali', sub: 'القلب • Dr. Aya • 10:25', pillLabel: 'تم النداء', pillColor: pal.blue })}
    ${U.personRow(pal, 16, 438, 328, 54, { name: 'Fatima Zahra', sub: 'القلب • Dr. Aya • 10:50', pillLabel: 'منتظر', pillColor: pal.amber })}
    ${U.personRow(pal, 16, 500, 328, 54, { name: 'Yousef Kareem', sub: 'الجلدية • Dr. Salma • 11:15', pillLabel: 'منتظر', pillColor: pal.amber })}
    ${btn(16, 620, 328, 44, 'نادِ التالي', pal, { kind: 'primary', def, size: 12 })}
    ${tMid(180, 680, 'كل إجراء يُحدّث الطابور عبر API ويظهر للطبيب والممرض', { size: 8, color: pal.muted })}
  `;
}

const DOC_FRAMES = [
  { caption: 'عيادة الطبيب — Console', body: docConsole, nav: DOC_NAV, active: 0 },
  { caption: 'جدول اليوم — Schedule', body: docSchedule, nav: DOC_NAV, active: 2 },
  { caption: 'طابور العيادة — Queue', body: docQueue, nav: DOC_NAV, active: 1 },
  { caption: 'مساعد العيادة — Scoped AI', body: docAi, nav: DOC_NAV, active: 3 },
];
const REC_FRAMES = [
  { caption: 'مكتب الاستقبال — Desk', body: recDesk, nav: REC_NAV, active: 0 },
  { caption: 'تسجيل الوصول — Check-in', body: recCheckin, nav: REC_NAV, active: 0 },
  { caption: 'حجز لمريض — Assist booking', body: recBooking, nav: REC_NAV, active: 2 },
  { caption: 'طابور اليوم — Live queue', body: recQueue, nav: REC_NAV, active: 1 },
];

function run() {
  ['light', 'dark'].forEach((theme) => {
    mobileBoard({
      file: `mobile_02_doctor_${theme}.svg`,
      title: 'مساحة الطبيب',
      subtitle: 'Doctor workspace — clinic console, schedule, scoped queue, scoped AI',
      theme,
      roleNote: 'تصحيح: لا تكرار «المرضى» في التنقل، ولا تسمية «Messages» للمساعد. الطبيب لا يحجز للمرضى.',
      frames: DOC_FRAMES.map((f) => ({ ...f, role: 'طبيب' })),
    });
    mobileBoard({
      file: `mobile_03_reception_${theme}.svg`,
      title: 'مساحة الاستقبال',
      subtitle: 'Reception desk — arrivals, check-in, patient booking, live queue',
      theme,
      roleNote: 'الحجز يتطلب مريضاً محدداً، وتسجيل الوصول يضيف للطابور الحقيقي فقط — بلا أسماء أو تذاكر وهمية.',
      frames: REC_FRAMES.map((f) => ({ ...f, role: 'استقبال' })),
    });
  });
}

module.exports = { run };
