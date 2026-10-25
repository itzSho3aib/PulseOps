const { P, t, tLeft, tMid, icon, card, pill, btn, metric, bar, spark, mobileBoard } = require('./mockup_lib');
const U = require('./mockup_ui');

const NURSE_NAV = [
  { label: 'نظرة عامة', icon: 'home' },
  { label: 'الطابور', icon: 'list' },
  { label: 'الوصول', icon: 'scan' },
  { label: 'AI', icon: 'bot' },
];
const MANAGER_NAV = [
  { label: 'القسم', icon: 'home' },
  { label: 'الطابور', icon: 'list' },
  { label: 'الجدول', icon: 'calendar' },
  { label: 'AI', icon: 'bot' },
];

function nurseOverview(pal, def) {
  return `
    ${U.head(pal, 'نظرة عامة على الطابور', 'Mona Ashraf • Giza Specialist Hospital', { badge: 'نطاق المستشفى', badgeW: 100 })}
    ${U.scopeNote(pal, 16, 140, 328, 'لا توجد واجهات علامات حيوية أو فرز طبي في الخادم الحالي — هذه الشاشة تعرض الطابور الحقيقي فقط.', { h: 62, color: pal.amber, iconName: 'alert' })}
    ${metric(pal, 19, 218, 103, 68, { label: 'في الانتظار', value: '5', sub: 'مرضى', iconName: 'users', color: pal.amber })}
    ${metric(pal, 130, 218, 103, 68, { label: 'تم النداء', value: '2', sub: 'الآن', iconName: 'bell', color: pal.blue })}
    ${metric(pal, 241, 218, 103, 68, { label: 'في الخدمة', value: '2', sub: 'عيادات', iconName: 'heart', color: pal.teal })}
    <rect x="16" y="304" width="328" height="112" rx="20" fill="${pal.card}" stroke="${pal.border}"/>
    ${t(330, 330, 'أطول انتظار حالياً', { size: 10, color: pal.sub, weight: 650 })}
    ${t(330, 354, 'Mohammed Ali', { size: 12, color: pal.text, weight: 800 })}
    ${t(330, 372, 'القلب • Dr. Aya • 14 دقيقة انتظار', { size: 8.6, color: pal.sub })}
    ${pill(28, 338, 86, 24, 'منتظر', pal, { bg: pal.amberSoft, fg: pal.amber, size: 8 })}
    ${U.sectionLabel(pal, 448, 'الطابور الآن', 'فتح القائمة')}
    ${U.personRow(pal, 16, 458, 328, 52, { name: 'Sara Ahmed', sub: 'القلب • Dr. Aya • في الخدمة', pillLabel: 'في الخدمة', pillColor: pal.teal })}
    ${U.personRow(pal, 16, 518, 328, 52, { name: 'Mohammed Ali', sub: 'القلب • Dr. Aya • 10:25', pillLabel: 'منتظر', pillColor: pal.amber })}
    ${U.personRow(pal, 16, 578, 328, 52, { name: 'Fatima Zahra', sub: 'القلب • Dr. Aya • 10:50', pillLabel: 'منتظر', pillColor: pal.amber })}
    ${btn(16, 646, 328, 38, 'نادِ التالي', pal, { kind: 'primary', def, size: 10.5 })}
  `;
}

function nurseArrivals(pal, def) {
  return `
    ${U.head(pal, 'الوصول والانتظار', 'متابعة من سجّل وصوله فعلاً اليوم', { badge: 'Giza Specialist', badgeW: 112 })}
    <rect x="16" y="140" width="328" height="42" rx="13" fill="${pal.card}" stroke="${pal.border}"/>
    ${tMid(180, 166, '7 وصلوا • 5 في الانتظار • 2 في الخدمة', { size: 9.2, color: pal.sub, weight: 650 })}
    ${U.appointmentRow(pal, 16, 196, 328, 78, { time: '10:00', title: 'Sara Ahmed', meta: 'Dr. Aya • القلب • وصل 09:52', status: 'في الخدمة', statusColor: pal.teal, actionLabel: 'تفاصيل' })}
    ${U.appointmentRow(pal, 16, 282, 328, 78, { time: '10:25', title: 'Mohammed Ali', meta: 'Dr. Aya • القلب • وصل 10:12', status: 'منتظر', statusColor: pal.amber, actionLabel: 'تفاصيل' })}
    ${U.appointmentRow(pal, 16, 368, 328, 78, { time: '10:50', title: 'Fatima Zahra', meta: 'Dr. Aya • القلب • وصل 10:40', status: 'منتظر', statusColor: pal.amber, actionLabel: 'تفاصيل' })}
    ${U.appointmentRow(pal, 16, 454, 328, 78, { time: '11:15', title: 'Yousef Kareem', meta: 'Dr. Salma • الجلدية • وصل 11:02', status: 'منتظر', statusColor: pal.amber, actionLabel: 'تفاصيل' })}
    ${U.scopeNote(pal, 16, 554, 328, 'الحالات تعرض الوصول والانتظار فقط — لا علامات حيوية أو ملاحظات سريرية مزيفة.', { h: 52, color: pal.amber, iconName: 'alert' })}
    ${tMid(180, 650, 'الوصول يُسجَّل عبر الاستقبال أو كشك QR — وليس من هذه الشاشة', { size: 8, color: pal.muted })}
  `;
}

function nurseDetail(pal, def) {
  return `
    ${U.head(pal, 'تفاصيل الدور', 'بيانات حقيقية من طابور القسم', { badge: 'قراءة تشغيلية', badgeW: 96 })}
    <rect x="16" y="140" width="328" height="150" rx="22" fill="${pal.card}" stroke="${pal.border}"/>
    <circle cx="310" cy="180" r="22" fill="url(#${def}-teal)"/>
    ${tMid(310, 186, 'M', { size: 15, color: '#FFFFFF', weight: 850 })}
    ${t(280, 174, 'Mohammed Ali', { size: 13, color: pal.text, weight: 820 })}
    ${t(280, 192, '+201022222222 • مريض مسجّل', { size: 8.2, color: pal.sub })}
    ${U.infoRow(pal, 28, 208, 304, 'الطبيب', 'Dr. Aya El-Banna • القلب', { h: 34 })}
    ${U.infoRow(pal, 28, 248, 304, 'الموعد', '10:25 ص • Giza Specialist', { h: 34 })}
    ${pill(28, 154, 84, 22, 'منتظر', pal, { bg: pal.amberSoft, fg: pal.amber, size: 8 })}
    ${metric(pal, 19, 306, 158, 72, { label: 'وقت الانتظار', value: '14 د', sub: 'منذ الوصول', iconName: 'clock', color: pal.amber })}
    ${metric(pal, 186, 306, 158, 72, { label: 'ترتيب الدور', value: '2', sub: 'في الطابور', iconName: 'list', color: pal.purple })}
    ${U.sectionLabel(pal, 406, 'حالة المسار')}
    ${U.infoRow(pal, 16, 416, 328, 'تم تسجيل الوصول', '09:52 ص', { iconName: 'check', h: 40, valueColor: pal.green })}
    ${U.infoRow(pal, 16, 462, 328, 'تم النداء', '—', { iconName: 'bell', h: 40 })}
    ${U.infoRow(pal, 16, 508, 328, 'بدأت الخدمة', '—', { iconName: 'heart', h: 40 })}
    ${U.scopeNote(pal, 16, 568, 328, 'لا توجد حقول علامات حيوية أو فرز — غير مدعومة في الـ API الحالي.', { h: 48, color: pal.amber, iconName: 'alert' })}
    ${btn(16, 632, 328, 42, 'نادِ المريض', pal, { kind: 'primary', def, size: 11 })}
    ${tMid(180, 684, 'تحديث الحالة يُرسل إلى الطابور فوراً', { size: 8, color: pal.muted })}
  `;
}

function nurseAi(pal, def) {
  return `
    ${U.head(pal, 'مساعد التمريض', 'نطاق: Giza Specialist Hospital', { badge: 'نطاق المستشفى', badgeW: 100 })}
    ${U.chatBubble(pal, 94, 142, 250, ['ما حالة طابور القلب الآن؟', 'ومن أطول انتظار؟'], 'user')}
    ${U.chatBubble(pal, 16, 220, 286, ['5 في الانتظار، 2 في الخدمة.', 'أطول انتظار: Mohammed Ali — 14 دقيقة.'], 'assistant')}
    ${U.chatBubble(pal, 94, 304, 250, ['أظهر لي الوصولين المتأخرين'], 'user')}
    ${U.chatBubble(pal, 16, 360, 286, ['لا يوجد وصولون متأخرون الآن.', 'كل المواعيد القادمة ضمن 15 دقيقة.'], 'assistant')}
    ${U.sectionLabel(pal, 456, 'أوامر سريعة')}
    ${U.chipRow(pal, 344, 466, ['ملخص الطابور', 'الوصول', 'تأخير المواعيد'], 0, 16, 30)}
    ${btn(16, 512, 328, 38, 'فتح قائمة الوصول', pal, { kind: 'ghost', def, size: 10 })}
    ${U.scopeNote(pal, 16, 564, 328, 'المساعد تشغيلي فقط: لا تشخيص، لا جرعات، ولا قراءة علامات حيوية.', { h: 50, color: pal.amber, iconName: 'alert' })}
    ${U.scopeNote(pal, 16, 624, 328, 'لا يظهر بيانات خارج مستشفى الممرض.', { h: 42, color: pal.teal, iconName: 'shield' })}
  `;
}

function mgrCommand(pal, def) {
  return `
    ${U.head(pal, 'لوحة مدير القسم', 'Walid El-Amri • القلب • Al-Shifa International', { badge: 'نطاق قسم', badgeW: 86 })}
    ${metric(pal, 19, 140, 103, 66, { label: 'مواعيد اليوم', value: '18', sub: 'من الخادم', iconName: 'calendar', color: pal.blue })}
    ${metric(pal, 130, 140, 103, 66, { label: 'في الطابور', value: '7', sub: 'الآن', iconName: 'users', color: pal.amber })}
    ${metric(pal, 241, 140, 103, 66, { label: 'متوسط الانتظار', value: '12 د', sub: 'اليوم', iconName: 'clock', color: pal.purple })}
    ${metric(pal, 19, 212, 103, 66, { label: 'القادم 7 أيام', value: '64', sub: 'محجوز', iconName: 'calendar', color: pal.teal })}
    ${metric(pal, 130, 212, 103, 66, { label: 'عدم الحضور', value: '6%', sub: '30 يوم', iconName: 'alert', color: pal.amber })}
    ${metric(pal, 241, 212, 103, 66, { label: 'إشغال العيادة', value: '82%', sub: 'اليوم', iconName: 'activity', color: pal.green })}
    <rect x="16" y="294" width="328" height="106" rx="20" fill="${pal.card}" stroke="${pal.border}"/>
    ${t(330, 320, 'مسار اليوم', { size: 10.5, color: pal.text, weight: 780 })}
    ${[['محجوز', '18', pal.blue], ['منتظر', '7', pal.amber], ['تم النداء', '2', pal.purple], ['في الخدمة', '2', pal.teal], ['مكتمل', '7', pal.green]].map(([label, val, color], i) => {
      const x = 330 - (i + 1) * 60 - i * 4;
      return `<rect x="${x}" y="334" width="60" height="52" rx="10" fill="${color}12" stroke="${color}22"/>${tMid(x + 30, 354, val, { size: 13, color, weight: 850 })}${tMid(x + 30, 372, label, { size: 7.4, color: pal.sub, weight: 600 })}`;
    }).join('')}
    <rect x="16" y="412" width="328" height="112" rx="20" fill="${pal.card}" stroke="${pal.border}"/>
    ${t(330, 438, 'مصادر التأخير', { size: 10.5, color: pal.text, weight: 780 })}
    ${[['تأخر بدء العيادة', .68, pal.amber], ['ازدحام الاستقبال', .42, pal.purple], ['انتظار نتائج', .27, pal.blue]].map(([label, val, color], i) => {
      const y = 450 + i * 22;
      return `${t(330, y + 8, label, { size: 7.8, color: pal.sub })}${bar(pal, 28, y, 190, 7, val, color)}${tLeft(230, y + 8, Math.round(val * 100) + '%', { size: 7.6, color: pal.muted })}`;
    }).join('')}
    <rect x="16" y="536" width="328" height="92" rx="20" fill="${pal.card}" stroke="${pal.border}"/>
    ${t(330, 562, 'استخدام العيادة بالساعة', { size: 10.5, color: pal.text, weight: 780 })}
    ${spark(pal, 28, 574, 304, 36, [20, 35, 30, 55, 70, 62, 84, 76, 58, 40], pal.teal)}
    ${t(330, 620, 'ذروة 11:00 — 84%', { size: 8, color: pal.teal, weight: 700 })}
    ${U.demoPill(pal, 16, 646)}
  `;
}

function mgrQueue(pal, def) {
  return `
    ${U.head(pal, 'طابور القسم', 'القلب فقط • عرض إشرافي', { badge: 'عرض فقط', badgeW: 82 })}
    ${U.scopeNote(pal, 16, 140, 328, 'هذه الشاشة للعرض فقط. النداء وتحديث الحالة من مكتب الاستقبال أو الطبيب.', { h: 52, color: pal.amber, iconName: 'alert' })}
    ${metric(pal, 19, 204, 103, 66, { label: 'في الانتظار', value: '7', sub: 'الآن', iconName: 'users', color: pal.amber })}
    ${metric(pal, 130, 204, 103, 66, { label: 'في الخدمة', value: '2', sub: 'عيادات', iconName: 'heart', color: pal.teal })}
    ${metric(pal, 241, 204, 103, 66, { label: 'متوسط الانتظار', value: '12 د', sub: 'اليوم', iconName: 'clock', color: pal.purple })}
    ${U.sectionLabel(pal, 294, 'الطابور الحالي')}
    ${U.personRow(pal, 16, 304, 328, 52, { name: 'Sara Ahmed', sub: 'Dr. Aya • 10:00 • في الخدمة', pillLabel: 'في الخدمة', pillColor: pal.teal })}
    ${U.personRow(pal, 16, 364, 328, 52, { name: 'Mohammed Ali', sub: 'Dr. Aya • 10:25 • 14 د', pillLabel: 'منتظر', pillColor: pal.amber })}
    ${U.personRow(pal, 16, 424, 328, 52, { name: 'Fatima Zahra', sub: 'Dr. Aya • 10:50 • 8 د', pillLabel: 'منتظر', pillColor: pal.amber })}
    ${U.personRow(pal, 16, 484, 328, 52, { name: 'Yousef Kareem', sub: 'Dr. Salma • 11:15 • 4 د', pillLabel: 'منتظر', pillColor: pal.amber })}
    ${U.scopeNote(pal, 16, 552, 328, 'لا يمكن لمدير القسم تغيير حالة مريض أو إلغاء موعد من هنا.', { h: 48, color: pal.red, iconName: 'lock' })}
    ${tMid(180, 650, 'البيانات تلقائية النطاق على قسم المدير من الخادم', { size: 8, color: pal.muted })}
  `;
}

function mgrSchedule(pal, def) {
  return `
    ${U.head(pal, 'جدول القسم', 'القلب • كل الأطباء • Al-Shifa International', { badge: 'نطاق قسم', badgeW: 86 })}
    ${U.chipRow(pal, 344, 140, ['كل الأطباء', 'Dr. Aya', 'Dr. Youssef', 'Dr. Ahmed'], 0, 16, 30)}
    ${U.appointmentRow(pal, 16, 184, 328, 80, { time: '10:00', title: 'Sara Ahmed', meta: 'Dr. Aya El-Banna • متابعة', status: 'في الخدمة', statusColor: pal.teal })}
    ${U.appointmentRow(pal, 16, 272, 328, 80, { time: '10:25', title: 'Mohammed Ali', meta: 'Dr. Aya El-Banna • متابعة', status: 'مؤكد', statusColor: pal.green })}
    ${U.appointmentRow(pal, 16, 360, 328, 80, { time: '10:50', title: 'Fatima Zahra', meta: 'Dr. Aya El-Banna • أول زيارة', status: 'مؤكد', statusColor: pal.green })}
    ${U.appointmentRow(pal, 16, 448, 328, 80, { time: '11:15', title: 'Yousef Kareem', meta: 'Dr. Youssef El-Sherif • متابعة', status: 'مؤكد', statusColor: pal.green })}
    ${U.appointmentRow(pal, 16, 536, 328, 80, { time: '11:40', title: 'Noor Abdullah', meta: 'Dr. Ahmed Hassan • استشارة', status: 'مؤكد', statusColor: pal.green })}
    ${tMid(180, 650, 'عرض فقط — لا حجز أو تعديل من حساب مدير القسم', { size: 8.2, color: pal.muted })}
  `;
}

function mgrAi(pal, def) {
  return `
    ${U.head(pal, 'مساعد القسم', 'تحليلات تشغيلية • قسم القلب فقط', { badge: 'نطاق قسم', badgeW: 86 })}
    ${U.chatBubble(pal, 94, 142, 250, ['ما أكبر عنق زجاجة في القسم اليوم؟'], 'user')}
    ${U.chatBubble(pal, 16, 196, 286, ['أكبر مصدر تأخير هو بدء العيادة متأخراً بنسبة 68%.', 'يليه ازدحام الاستقبال 42%.'], 'assistant')}
    ${U.chatBubble(pal, 94, 294, 250, ['قارن إشغال اليوم بالأمس'], 'user')}
    ${U.chatBubble(pal, 16, 348, 286, ['إشغال اليوم 82% مقابل 76% أمس.', 'الذروة متوقعة 11:00 — 84%.'], 'assistant')}
    ${U.sectionLabel(pal, 446, 'تحليلات جاهزة')}
    ${U.chipRow(pal, 344, 456, ['مصادر التأخير', 'الإشغال', 'عدم الحضور'], 0, 16, 30)}
    ${U.scopeNote(pal, 16, 506, 328, 'المساعد لا يرى بيانات مرضى خارج قسم المدير.', { h: 46, color: pal.teal, iconName: 'shield' })}
    ${U.scopeNote(pal, 16, 560, 328, 'لا يقدّم قرارات توظيف أو عقوبات — تحليلات تشغيلية فقط.', { h: 48, color: pal.amber, iconName: 'alert' })}
    ${tMid(180, 646, 'كل الأرقام من /analytics بنطاق القسم', { size: 8, color: pal.muted })}
  `;
}

const NURSE_FRAMES = [
  { caption: 'الطابور — Queue overview', body: nurseOverview, nav: NURSE_NAV, active: 0 },
  { caption: 'الوصول — Arrivals', body: nurseArrivals, nav: NURSE_NAV, active: 2 },
  { caption: 'تفاصيل الدور — Queue item', body: nurseDetail, nav: NURSE_NAV, active: 1 },
  { caption: 'مساعد التمريض — Scoped AI', body: nurseAi, nav: NURSE_NAV, active: 3 },
];
const MANAGER_FRAMES = [
  { caption: 'قيادة القسم — Command', body: mgrCommand, nav: MANAGER_NAV, active: 0 },
  { caption: 'طابور القسم — View only', body: mgrQueue, nav: MANAGER_NAV, active: 1 },
  { caption: 'جدول القسم — Schedule', body: mgrSchedule, nav: MANAGER_NAV, active: 2 },
  { caption: 'مساعد القسم — Scoped AI', body: mgrAi, nav: MANAGER_NAV, active: 3 },
];

function run() {
  ['light', 'dark'].forEach((theme) => {
    mobileBoard({
      file: `mobile_04_nurse_${theme}.svg`,
      title: 'مساحة التمريض',
      subtitle: 'Nurse workspace — honest queue scope, arrivals, queue detail, scoped AI',
      theme,
      roleNote: 'تصحيح: «Triage Desk» أصبح «نظرة عامة على الطابور» لأن الخادم لا يوفّر علامات حيوية أو فرزاً طبياً.',
      frames: NURSE_FRAMES.map((f) => ({ ...f, role: 'ممرض' })),
    });
    mobileBoard({
      file: `mobile_05_manager_${theme}.svg`,
      title: 'مساحة مدير القسم',
      subtitle: 'Department manager — scoped analytics, view-only queue, schedule, scoped AI',
      theme,
      roleNote: 'مدير القسم يرى قسمه فقط: لا إجراءات سريرية، لا إدارة على مستوى المستشفى، ولا بيانات أقسام أخرى.',
      frames: MANAGER_FRAMES.map((f) => ({ ...f, role: 'مدير قسم' })),
    });
  });
}

module.exports = { run };
