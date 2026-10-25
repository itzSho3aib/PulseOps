const { P, t, tLeft, tMid, icon, card, pill, btn, metric, bar, spark, mobileBoard } = require('./mockup_lib');
const U = require('./mockup_ui');

const ADMIN_NAV = [
  { label: 'القيادة', icon: 'home' },
  { label: 'الطابور', icon: 'list' },
  { label: 'الجدول', icon: 'calendar' },
  { label: 'AI', icon: 'bot' },
];
const SYS_NAV = [
  { label: 'المنصة', icon: 'home' },
  { label: 'المستشفيات', icon: 'building' },
  { label: 'مراقبة', icon: 'activity' },
  { label: 'AI', icon: 'bot' },
];

const HOSPITALS = [
  ['Cairo General Hospital', 'القاهرة • admin.cairo', 'Mahmoud Salem'],
  ['Al-Shifa International Hospital', 'القاهرة • admin.alshifa', 'Ahmed Radwan'],
  ['Nile Medical Center', 'القاهرة • admin.nile', 'Nadia Kawash'],
  ['Alexandria Medical Group', 'الإسكندرية • admin.alex', 'Hossam Hassan'],
  ['Giza Specialist Hospital', 'الجيزة • admin.giza', 'Rania Mostafa'],
  ['Delta Medical Center', 'المنصورة • admin.delta', 'Sherif Kamal'],
];

function adminCommand(pal, def) {
  return `
    ${U.head(pal, 'مركز قيادة المستشفى', 'Ahmed Radwan • Al-Shifa International Hospital', { badge: 'نطاق مستشفى', badgeW: 92 })}
    ${metric(pal, 19, 140, 103, 66, { label: 'مواعيد اليوم', value: '42', sub: 'كل الأقسام', iconName: 'calendar', color: pal.blue })}
    ${metric(pal, 130, 140, 103, 66, { label: 'في الطوابير', value: '16', sub: 'الآن', iconName: 'users', color: pal.amber })}
    ${metric(pal, 241, 140, 103, 66, { label: 'متوسط الانتظار', value: '11 د', sub: 'اليوم', iconName: 'clock', color: pal.purple })}
    ${metric(pal, 19, 212, 103, 66, { label: 'القادم 7 أيام', value: '186', sub: 'محجوز', iconName: 'calendar', color: pal.teal })}
    ${metric(pal, 130, 212, 103, 66, { label: 'عدم الحضور', value: '5%', sub: '30 يوم', iconName: 'alert', color: pal.amber })}
    ${metric(pal, 241, 212, 103, 66, { label: 'أقسام نشطة', value: '6', sub: 'الآن', iconName: 'building', color: pal.green })}
    <rect x="16" y="294" width="328" height="104" rx="20" fill="${pal.card}" stroke="${pal.border}"/>
    ${t(330, 320, 'مسار المستشفى اليوم', { size: 10.5, color: pal.text, weight: 780 })}
    ${[['محجوز', '42', pal.blue], ['منتظر', '16', pal.amber], ['تم النداء', '4', pal.purple], ['في الخدمة', '5', pal.teal], ['مكتمل', '18', pal.green]].map(([label, val, color], i) => {
      const x = 330 - (i + 1) * 60 - i * 4;
      return `<rect x="${x}" y="334" width="60" height="52" rx="10" fill="${color}12" stroke="${color}22"/>${tMid(x + 30, 354, val, { size: 13, color, weight: 850 })}${tMid(x + 30, 372, label, { size: 7.2, color: pal.sub, weight: 600 })}`;
    }).join('')}
    <rect x="16" y="410" width="328" height="108" rx="20" fill="${pal.card}" stroke="${pal.border}"/>
    ${t(330, 436, 'مصادر التأخير حسب القسم', { size: 10.5, color: pal.text, weight: 780 })}
    ${[['القلب', .68, pal.amber], ['الجلدية', .46, pal.purple], ['الأسنان', .31, pal.blue]].map(([label, val, color], i) => {
      const y = 448 + i * 21;
      return `${t(330, y + 8, label, { size: 7.8, color: pal.sub })}${bar(pal, 28, y, 190, 7, val, color)}${tLeft(230, y + 8, Math.round(val * 100) + '%', { size: 7.6, color: pal.muted })}`;
    }).join('')}
    <rect x="16" y="530" width="328" height="96" rx="20" fill="${pal.card}" stroke="${pal.border}"/>
    ${t(330, 556, 'إشغال المستشفى بالساعة', { size: 10.5, color: pal.text, weight: 780 })}
    ${spark(pal, 28, 568, 304, 40, [18, 32, 44, 58, 74, 68, 82, 71, 54, 38], pal.teal)}
    ${t(330, 618, 'ذروة 11:00 — 82%', { size: 8, color: pal.teal, weight: 700 })}
    ${U.demoPill(pal, 16, 646)}
  `;
}

function adminQueue(pal, def) {
  return `
    ${U.head(pal, 'طابور المستشفى', 'كل الأقسام • Al-Shifa International', { badge: 'مباشر', badgeW: 72 })}
    ${U.chipRow(pal, 344, 140, ['كل الأقسام', 'القلب', 'الجلدية', 'الأسنان'], 0, 16, 30)}
    ${metric(pal, 19, 182, 103, 64, { label: 'في الانتظار', value: '16', sub: 'كل الأقسام', iconName: 'users', color: pal.amber })}
    ${metric(pal, 130, 182, 103, 64, { label: 'في الخدمة', value: '5', sub: 'عيادات', iconName: 'heart', color: pal.teal })}
    ${metric(pal, 241, 182, 103, 64, { label: 'مكتمل اليوم', value: '18', sub: 'زيارة', iconName: 'check', color: pal.green })}
    ${U.sectionLabel(pal, 268, 'الطابور الآن', 'تحديث')}
    ${U.personRow(pal, 16, 278, 328, 52, { name: 'Sara Ahmed', sub: 'القلب • Dr. Aya • في الخدمة', pillLabel: 'في الخدمة', pillColor: pal.teal })}
    ${U.personRow(pal, 16, 338, 328, 52, { name: 'Mohammed Ali', sub: 'القلب • Dr. Aya • 14 د', pillLabel: 'منتظر', pillColor: pal.amber })}
    ${U.personRow(pal, 16, 398, 328, 52, { name: 'Fatima Zahra', sub: 'القلب • Dr. Aya • 9 د', pillLabel: 'منتظر', pillColor: pal.amber })}
    ${U.personRow(pal, 16, 458, 328, 52, { name: 'Yousef Kareem', sub: 'الجلدية • Dr. Salma • 6 د', pillLabel: 'منتظر', pillColor: pal.amber })}
    ${U.personRow(pal, 16, 518, 328, 52, { name: 'Noor Abdullah', sub: 'الأسنان • Dr. Hassan • 3 د', pillLabel: 'منتظر', pillColor: pal.amber })}
    ${U.personRow(pal, 16, 578, 328, 52, { name: 'Khalid Saad', sub: 'القلب • Dr. Youssef • 2 د', pillLabel: 'منتظر', pillColor: pal.amber })}
    ${btn(16, 646, 328, 38, 'نادِ التالي', pal, { kind: 'primary', def, size: 10.5 })}
  `;
}

function adminSchedule(pal, def) {
  return `
    ${U.head(pal, 'جدول العيادات', 'كل أقسام Al-Shifa • مواعيد حقيقية', { badge: 'نطاق مستشفى', badgeW: 92 })}
    ${U.chipRow(pal, 344, 138, ['كل الأقسام', 'القلب', 'الجلدية', 'الأسنان'], 0, 16, 28)}
    ${U.chipRow(pal, 344, 172, ['كل الأطباء', 'Dr. Aya', 'Dr. Youssef', 'Dr. Salma'], 0, 16, 28)}
    ${U.appointmentRow(pal, 16, 212, 328, 76, { time: '10:00', title: 'Sara Ahmed', meta: 'Dr. Aya El-Banna • القلب', status: 'في الخدمة', statusColor: pal.teal })}
    ${U.appointmentRow(pal, 16, 296, 328, 76, { time: '10:25', title: 'Mohammed Ali', meta: 'Dr. Aya El-Banna • القلب', status: 'مؤكد', statusColor: pal.green })}
    ${U.appointmentRow(pal, 16, 380, 328, 76, { time: '10:50', title: 'Fatima Zahra', meta: 'Dr. Aya El-Banna • القلب', status: 'مؤكد', statusColor: pal.green })}
    ${U.appointmentRow(pal, 16, 464, 328, 76, { time: '11:15', title: 'Yousef Kareem', meta: 'Dr. Salma Kamel • الجلدية', status: 'مؤكد', statusColor: pal.green })}
    ${U.appointmentRow(pal, 16, 548, 328, 76, { time: '11:40', title: 'Noor Abdullah', meta: 'Dr. Hassan Kamel • الأسنان', status: 'مؤكد', statusColor: pal.green })}
    ${tMid(180, 650, 'عرض وإدارة تشغيلية — الحجز باسم المريض من الاستقبال فقط', { size: 8, color: pal.muted })}
  `;
}

function adminAi(pal, def) {
  return `
    ${U.head(pal, 'مساعد العمليات', 'نطاق: Al-Shifa International Hospital', { badge: 'نطاق مستشفى', badgeW: 92 })}
    ${U.chatBubble(pal, 94, 142, 250, ['أين عنق الزجاجة اليوم؟', 'وما أكثر قسم ازدحاماً؟'], 'user')}
    ${U.chatBubble(pal, 16, 220, 286, ['أكبر تأخير في قسم القلب — 68%.', 'أكثر قسم ازدحاماً: القلب (16 في الطابور).'], 'assistant')}
    ${U.chatBubble(pal, 94, 304, 250, ['أظهر إشغال الأقسام'], 'user')}
    ${U.chatBubble(pal, 16, 360, 286, ['القلب 82%، الجلدية 61%، الأسنان 47%.', 'الذروة المتوقعة 11:00.'], 'assistant')}
    ${U.sectionLabel(pal, 456, 'تحليلات جاهزة')}
    ${U.chipRow(pal, 344, 466, ['ازدحام الأقسام', 'الإشغال', 'عدم الحضور'], 0, 16, 30)}
    ${U.scopeNote(pal, 16, 512, 328, 'المساعد يرى مستشفى واحد فقط — لا شبكة ولا بيانات منصة.', { h: 46, color: pal.teal, iconName: 'shield' })}
    ${U.scopeNote(pal, 16, 566, 328, 'لا يغيّر مواعيد أو طوابير تلقائياً — كل إجراء يحتاج تأكيداً بشرياً.', { h: 48, color: pal.amber, iconName: 'alert' })}
    ${tMid(180, 646, 'كل التحليلات من /analytics بنطاق المستشفى', { size: 8, color: pal.muted })}
  `;
}

function sysCommand(pal, def) {
  return `
    ${U.head(pal, 'مركز المنصة', 'System Administrator • نطاق كل المستشفيات', { badge: 'نطاق المنصة', badgeW: 92 })}
    ${metric(pal, 19, 140, 158, 66, { label: 'API', value: 'متصل', sub: 'صحة الخدمة', iconName: 'activity', color: pal.green, size: 14 })}
    ${metric(pal, 186, 140, 158, 66, { label: 'قاعدة البيانات', value: 'متصلة', sub: 'PostgreSQL', iconName: 'building', color: pal.green, size: 14 })}
    ${metric(pal, 19, 212, 158, 66, { label: 'الطوابير', value: 'مباشر', sub: 'WebSocket', iconName: 'list', color: pal.teal, size: 14 })}
    ${metric(pal, 186, 212, 158, 66, { label: 'المساعد', value: 'متاح', sub: 'AI provider', iconName: 'bot', color: pal.blue, size: 14 })}
    <rect x="16" y="292" width="328" height="188" rx="20" fill="${pal.card}" stroke="${pal.border}"/>
    ${t(330, 318, 'آخر أحداث التدقيق', { size: 10.5, color: pal.text, weight: 780 })}
    ${pill(232, 304, 98, 22, 'Audit log', pal, { bg: pal.blueSoft, fg: pal.blue, size: 7.6 })}
    ${[['تسجيل دخول ناجح', 'منذ دقيقتين', 'user', pal.green], ['تحديث طابور', 'منذ 4 دقائق', 'list', pal.teal], ['حجز موعد', 'منذ 7 دقائق', 'calendar', pal.blue], ['تغيير إعداد', 'منذ 12 دقيقة', 'settings', pal.purple]].map(([label, time, ic, color], i) => {
      const y = 338 + i * 34;
      return `<circle cx="314" cy="${y + 10}" r="10" fill="${color}18"/>${icon(ic, 307, y + 3, 14, color)}${t(294, y + 9, label, { size: 8.8, color: pal.text, weight: 650 })}${tLeft(40, y + 9, time, { size: 7.6, color: pal.muted })}`;
    }).join('')}
    <rect x="16" y="494" width="328" height="92" rx="20" fill="${pal.card}" stroke="${pal.border}"/>
    ${t(330, 520, 'نطاق المنصة', { size: 10.5, color: pal.text, weight: 780 })}
    ${t(330, 542, '6 مستشفيات • 97 طبيباً في الكتالوج', { size: 8.6, color: pal.sub })}
    ${t(330, 560, 'لا إجراءات سريرية من حساب المنصة', { size: 8.6, color: pal.amber, weight: 650 })}
    ${U.demoPill(pal, 16, 610)}
    ${U.scopeNote(pal, 16, 638, 328, 'كل حالة هنا من /health و/audit-logs — بلا بيانات مرضى.', { h: 42, color: pal.teal, iconName: 'shield' })}
  `;
}

function sysNetwork(pal, def) {
  return `
    ${U.head(pal, 'شبكة المستشفيات', '6 مستشفيات • نطاق المنصة', { badge: 'بديل التوجيه الخاطئ', badgeW: 138 })}
    ${U.scopeNote(pal, 16, 140, 328, 'هذه الشاشة بديل عن توجيه «Hospital Mesh» الخاطئ إلى مواعيد المرضى — لا تعرض أي موعد أو مريض.', { h: 52, color: pal.amber, iconName: 'alert' })}
    ${HOSPITALS.map((h, i) => {
      const y = 202 + i * 62;
      return `<rect x="16" y="${y}" width="328" height="54" rx="16" fill="${pal.card}" stroke="${pal.border}"/>
        <circle cx="310" cy="${y + 27}" r="16" fill="url(#${def}-teal)"/>
        ${tMid(310, y + 32, h[0].slice(0, 1), { size: 12, color: '#FFFFFF', weight: 850 })}
        ${t(282, y + 21, h[0], { size: 9.8, color: pal.text, weight: 760 })}
        ${t(282, y + 37, h[1] + ' • ' + h[2], { size: 7.6, color: pal.sub })}
        ${pill(28, y + 16, 66, 22, 'متصل', pal, { bg: pal.greenSoft, fg: pal.green, size: 7.6 })}`;
    }).join('')}
    ${tMid(180, 600, 'فتح النطاق يظهر المستشفى فقط — بلا مواعيد أو بيانات مرضى', { size: 8, color: pal.muted })}
    ${U.scopeNote(pal, 16, 620, 328, 'لا إجراءات سريرية أو مالية من حساب مدير المنصة.', { h: 42, color: pal.red, iconName: 'lock' })}
  `;
}

function sysQueue(pal, def) {
  return `
    ${U.head(pal, 'مراقبة الطوابير', 'كل المستشفيات • قراءة فقط', { badge: 'قراءة فقط', badgeW: 82 })}
    ${U.scopeNote(pal, 16, 140, 328, 'مراقبة تشغيلية فقط. لا يمكن نداء مريض أو تغيير حالة طابور من حساب المنصة.', { h: 52, color: pal.amber, iconName: 'lock' })}
    ${HOSPITALS.map((h, i) => {
      const y = 202 + i * 62;
      return `<rect x="16" y="${y}" width="328" height="54" rx="16" fill="${pal.card}" stroke="${pal.border}"/>
        <circle cx="310" cy="${y + 27}" r="16" fill="${pal.card2}" stroke="${pal.border}"/>
        ${icon('activity', 303, y + 20, 14, pal.teal)}
        ${t(282, y + 21, h[0], { size: 9.8, color: pal.text, weight: 760 })}
        ${t(282, y + 37, h[1], { size: 7.6, color: pal.sub })}
        ${pill(28, y + 16, 84, 22, 'مراقبة مباشرة', pal, { bg: pal.tealSoft, fg: pal.teal, size: 7.2 })}`;
    }).join('')}
    ${tMid(180, 600, 'الأعداد الحقيقية تُعرض في التطبيق من /queues — لا أرقام وهمية هنا', { size: 8, color: pal.muted })}
  `;
}

function sysAi(pal, def) {
  return `
    ${U.head(pal, 'قياس المساعد', 'استخدام النموذج والزمن — بلا محتوى مرضى', { badge: 'Telemetry', badgeW: 82 })}
    ${metric(pal, 19, 140, 158, 66, { label: 'طلبات اليوم', value: '128', sub: 'كل الأدوار', iconName: 'bot', color: pal.blue })}
    ${metric(pal, 186, 140, 158, 66, { label: 'متوسط الزمن', value: '1.8 ث', sub: 'p95 3.4 ث', iconName: 'clock', color: pal.teal })}
    ${metric(pal, 19, 212, 158, 66, { label: 'معدل الفشل', value: '2.1%', sub: 'آخر 24 ساعة', iconName: 'alert', color: pal.amber })}
    ${metric(pal, 186, 212, 158, 66, { label: 'Fallback', value: '4', sub: 'تحويل نموذج', iconName: 'refresh', color: pal.purple })}
    <rect x="16" y="292" width="328" height="126" rx="20" fill="${pal.card}" stroke="${pal.border}"/>
    ${t(330, 318, 'زمن الاستجابة — 24 ساعة', { size: 10.5, color: pal.text, weight: 780 })}
    ${spark(pal, 28, 332, 304, 58, [12, 18, 15, 24, 30, 22, 36, 28, 20, 16, 26, 19], pal.blue)}
    ${t(330, 404, 'ذروة 14:00 — 36 طلباً/ساعة', { size: 7.8, color: pal.sub })}
    <rect x="16" y="432" width="328" height="154" rx="20" fill="${pal.card}" stroke="${pal.border}"/>
    ${t(330, 458, 'أحداث التدقيق', { size: 10.5, color: pal.text, weight: 780 })}
    ${[['توليد رد مساعد', 'نطاق: مستشفى', '1.4 ث', pal.teal], ['رفض طلب غير مصرح', '403', '—', pal.red], ['تحويل إلى fallback', 'AI provider', '2.1 ث', pal.amber], ['تسجيل استخدام', 'بلا محتوى', '—', pal.blue]].map(([label, meta, time, color], i) => {
      const y = 474 + i * 26;
      return `<circle cx="314" cy="${y + 8}" r="8" fill="${color}18"/>${icon('shield', 308, y + 2, 12, color)}${t(298, y + 8, label, { size: 8.2, color: pal.text, weight: 650 })}${t(204, y + 8, meta, { size: 7.4, color: pal.muted })}${tLeft(36, y + 8, time, { size: 7.4, color: pal.sub })}`;
    }).join('')}
    ${U.scopeNote(pal, 16, 600, 328, 'لا يُخزَّن نص المحادثة أو بيانات المريض في القياسات.', { h: 42, color: pal.teal, iconName: 'shield' })}
  `;
}

const ADMIN_FRAMES = [
  { caption: 'مركز القيادة — Hospital-wide', body: adminCommand, nav: ADMIN_NAV, active: 0 },
  { caption: 'طابور المستشفى — Live', body: adminQueue, nav: ADMIN_NAV, active: 1 },
  { caption: 'جدول العيادات — All departments', body: adminSchedule, nav: ADMIN_NAV, active: 2 },
  { caption: 'مساعد العمليات — Hospital scope', body: adminAi, nav: ADMIN_NAV, active: 3 },
];
const SYS_FRAMES = [
  { caption: 'مركز المنصة — Health & audit', body: sysCommand, nav: SYS_NAV, active: 0 },
  { caption: 'شبكة المستشفيات — Corrected route', body: sysNetwork, nav: SYS_NAV, active: 1 },
  { caption: 'مراقبة الطوابير — Read only', body: sysQueue, nav: SYS_NAV, active: 2 },
  { caption: 'قياس المساعد — AI telemetry', body: sysAi, nav: SYS_NAV, active: 3 },
];

function run() {
  ['light', 'dark'].forEach((theme) => {
    mobileBoard({
      file: `mobile_06_admin_${theme}.svg`,
      title: 'مساحة مدير المستشفى',
      subtitle: 'Hospital admin — hospital-wide operations, queue, schedule, scoped AI',
      theme,
      roleNote: 'مدير المستشفى ليس مدير منصة: لا صحة نظام أو تدقيق مركزي، ولا إدارة لشبكة المستشفيات.',
      frames: ADMIN_FRAMES.map((f) => ({ ...f, role: 'مدير مستشفى' })),
    });
    mobileBoard({
      file: `mobile_07_system_admin_${theme}.svg`,
      title: 'مساحة مدير المنصة',
      subtitle: 'System administrator — platform health, hospital network, read-only monitoring, AI telemetry',
      theme,
      roleNote: 'تصحيح: «Hospital Mesh» لم يعد يفتح مواعيد المرضى. المنصة تراقب فقط ولا تنفّذ إجراءات سريرية.',
      frames: SYS_FRAMES.map((f) => ({ ...f, role: 'مدير منصة' })),
    });
  });
}

module.exports = { run };
