const { P, t, tLeft, tMid, icon, card, pill, btn, metric, bar, spark, qrDemo, mobileBoard } = require('./mockup_lib');
const U = require('./mockup_ui');

const NAV = [
  { label: 'الرئيسية', icon: 'home' },
  { label: 'الأطباء', icon: 'users' },
  { label: 'مواعيدي', icon: 'calendar' },
  { label: 'المساعد', icon: 'bot' },
];

function home(pal, def) {
  return `
    ${U.head(pal, 'صباح الخير، Sara', 'الأربعاء 21 أكتوبر 2026', { badge: 'مريض معتمد', badgeW: 108 })}
    <rect x="16" y="140" width="328" height="156" rx="22" fill="url(#${def}-hero)"/>
    <circle cx="316" cy="170" r="66" fill="#18D9FF" opacity=".16"/>
    ${qrDemo(pal, 30, 158, 104)}
    ${t(320, 176, 'بطاقة الحضور الذكية', { size: 12.5, color: '#FFFFFF', weight: 820 })}
    ${t(320, 194, 'تُولَّد من الخادم عند فتح الشاشة', { size: 8.4, color: 'rgba(255,255,255,.76)' })}
    ${t(320, 214, 'Sara Ahmed', { size: 10, color: '#FFFFFF', weight: 750 })}
    ${t(320, 230, 'PO-••••••••', { size: 9, color: 'rgba(255,255,255,.8)' })}
    ${pill(236, 244, 84, 22, 'غير قابل للمسح', pal, { bg: 'rgba(255,255,255,.16)', fg: '#FFFFFF', size: 7.6 })}
    <rect x="16" y="308" width="328" height="116" rx="20" fill="${pal.card}" stroke="${pal.border}"/>
    ${t(330, 334, 'الموعد القادم', { size: 10, color: pal.teal, weight: 750 })}
    ${t(330, 356, 'Dr. Aya El-Banna', { size: 13, color: pal.text, weight: 820 })}
    ${t(330, 374, 'القلب والأوعية الدموية', { size: 8.8, color: pal.sub })}
    ${t(330, 392, 'Giza Specialist Hospital', { size: 8.6, color: pal.sub })}
    ${pill(226, 402, 104, 22, 'جمع 23 أكت • 1:00 م', pal, { bg: pal.tealSoft, fg: pal.teal, size: 7.8 })}
    ${btn(30, 372, 74, 32, 'التفاصيل', pal, { kind: 'ghost', def, size: 9 })}
    ${U.sectionLabel(pal, 452, 'إجراءات سريعة')}
    ${[['calendar', 'احجز موعد'], ['users', 'دليل الأطباء'], ['calendar', 'مواعيدي'], ['bot', 'المساعد']].map(([ic, label], i) => {
      const x = i % 2 === 0 ? 186 : 16;
      const y = 462 + Math.floor(i / 2) * 66;
      return `<rect x="${x}" y="${y}" width="158" height="58" rx="16" fill="${pal.card}" stroke="${pal.border}"/>${icon(ic, x + 132, y + 20, 18, i % 2 ? pal.blue : pal.teal)}${t(x + 122, y + 28, label, { size: 9.4, color: pal.text, weight: 700 })}${t(x + 122, y + 44, 'من الخادم مباشرة', { size: 7.4, color: pal.muted })}`;
    }).join('')}
    <rect x="16" y="596" width="328" height="68" rx="18" fill="${pal.card2}" stroke="${pal.border}"/>
    ${icon('list', 320, 614, 18, pal.purple)}
    ${t(300, 622, 'طابور اليوم', { size: 10.5, color: pal.text, weight: 780 })}
    ${t(300, 638, 'سجّل وصولك من الاستقبال لمعرفة دورك', { size: 8.2, color: pal.sub })}
    ${pill(28, 614, 92, 24, 'غير مسجَّل', pal, { bg: pal.card, fg: pal.muted, size: 8 })}
  `;
}

function directory(pal, def) {
  return `
    ${U.head(pal, 'دليل الأطباء', 'كل المستشفيات • نتائج مباشرة من الخادم', { badge: '6 مستشفيات', badgeW: 96 })}
    ${U.fieldBox(pal, 16, 140, 328, 42, null, 'search', 'ابحث باسم الطبيب أو التخصص')}
    ${U.sectionLabel(pal, 200, 'المستشفى')}
    ${U.chipRow(pal, 344, 208, ['كل المستشفيات', 'Giza Specialist', 'Al-Shifa', 'Nile Medical'], 0, 16, 28)}
    ${U.sectionLabel(pal, 248, 'التخصص')}
    ${U.chipRow(pal, 344, 256, ['كل التخصصات', 'القلب', 'الجلدية', 'الأسنان'], 0, 16, 28)}
    ${pill(200, 294, 144, 26, '97 طبيب متاح • 6 مستشفى', pal, { bg: pal.tealSoft, fg: pal.teal, size: 8.4 })}
    ${U.doctorCard(pal, 16, 330, 328, 94, { name: 'Dr. Aya El-Banna', specialty: 'القلب والأوعية الدموية', hospital: 'Giza Specialist Hospital', actionLabel: 'حجز' })}
    ${U.doctorCard(pal, 16, 432, 328, 94, { name: 'Dr. Youssef El-Sherif', specialty: 'القلب والأوعية الدموية', hospital: 'Al-Shifa International Hospital', actionLabel: 'حجز' })}
    ${U.doctorCard(pal, 16, 534, 328, 94, { name: 'Dr. Salma Kamel', specialty: 'طب الأسرة', hospital: 'Al-Shifa International Hospital', actionLabel: 'حجز' })}
    ${tMid(180, 650, 'الفلترة تعمل عبر hospital_id و specialty — بلا بيانات وهمية', { size: 8.2, color: pal.muted })}
  `;
}

function booking1(pal, def) {
  const slots = [['1:00 م', true], ['1:25 م', true], ['1:50 م', true], ['2:15 م', true], ['2:40 م', false], ['3:05 م', false], ['3:30 م', true], ['3:55 م', true]];
  return `
    ${U.head(pal, 'حجز موعد جديد', 'اختر المستشفى والقسم والوقت')}
    ${U.stepHeader(pal, 138, 1)}
    <rect x="16" y="194" width="328" height="50" rx="15" fill="${pal.card}" stroke="${pal.border}"/>
    ${icon('building', 320, 210, 16, pal.teal)}
    ${t(300, 216, 'المستشفى', { size: 8.6, color: pal.sub })}
    ${t(300, 232, 'Giza Specialist Hospital', { size: 10.5, color: pal.text, weight: 780 })}
    ${t(28, 226, 'تغيير', { size: 9, color: pal.teal, weight: 700 })}
    ${U.sectionLabel(pal, 264, 'القسم')}
    ${U.chipRow(pal, 344, 272, ['القلب', 'الجلدية', 'الأسنان', 'العيون'], 0, 16, 26)}
    ${U.sectionLabel(pal, 312, 'الطبيب')}
    ${U.personRow(pal, 16, 320, 328, 48, { name: 'Dr. Aya El-Banna', sub: 'القلب • 25 دقيقة للاستشارة', pillLabel: 'متاح', pillColor: pal.green })}
    ${U.personRow(pal, 16, 374, 328, 48, { name: 'Dr. Kareem El-Banna', sub: 'القلب • 25 دقيقة للاستشارة', pillLabel: 'متاح', pillColor: pal.green })}
    ${U.sectionLabel(pal, 442, 'التاريخ')}
    ${U.chipRow(pal, 344, 450, ['أرب 21 أكت', 'خمي 22', 'جمع 23', 'سبت 24', 'أحد 25'], 2, 16, 42)}
    ${U.sectionLabel(pal, 506, 'الأوقات المتاحة')}
    ${slots.map(([label, ok], i) => {
      const x = 344 - (i % 4 + 1) * 76 - (i % 4) * 6;
      const y = 514 + Math.floor(i / 4) * 40;
      const bg = ok ? (i === 0 ? `url(#${def}-brand)` : pal.card) : pal.card2;
      const fg = ok ? (i === 0 ? '#FFFFFF' : pal.text) : pal.muted;
      return `<rect x="${x}" y="${y}" width="76" height="34" rx="11" fill="${bg}" stroke="${ok ? pal.border : 'none'}"/>${tMid(x + 38, y + 21, label, { size: 9.6, color: fg, weight: i === 0 ? 800 : 650 })}`;
    }).join('')}
    ${U.trustNote(pal, 606, 'الوقت المتاح يُقفل فور التأكيد في جدول الطبيب')}
    ${btn(16, 626, 328, 44, 'متابعة للمراجعة', pal, { kind: 'primary', def, size: 12 })}
    ${tMid(180, 682, 'الخطوة التالية: مراجعة الملخص ثم تأكيد الحجز', { size: 8, color: pal.muted })}
  `;
}

function booking2(pal, def) {
  return `
    ${U.head(pal, 'مراجعة الحجز', 'راجع التفاصيل قبل التأكيد النهائي')}
    ${U.stepHeader(pal, 138, 2)}
    <rect x="16" y="194" width="328" height="286" rx="22" fill="${pal.card}" stroke="${pal.border}"/>
    ${t(330, 222, 'ملخص الحجز', { size: 12, color: pal.text, weight: 820 })}
    ${pill(240, 208, 90, 22, 'من الخادم', pal, { bg: pal.blueSoft, fg: pal.blue, size: 7.8 })}
    ${U.infoRow(pal, 28, 238, 304, 'المستشفى', 'Giza Specialist Hospital', { iconName: 'building', h: 40 })}
    ${U.infoRow(pal, 28, 284, 304, 'القسم', 'القلب والأوعية الدموية', { iconName: 'heart', h: 40 })}
    ${U.infoRow(pal, 28, 330, 304, 'الطبيب', 'Dr. Aya El-Banna', { iconName: 'user', h: 40 })}
    ${U.infoRow(pal, 28, 376, 304, 'التاريخ', 'جمع 23 أكت 2026', { iconName: 'calendar', h: 40 })}
    ${U.infoRow(pal, 28, 422, 304, 'الوقت', '1:00 م — 1:25 م', { iconName: 'clock', h: 40 })}
    ${U.scopeNote(pal, 16, 494, 328, 'الحجز يستهلك وقتاً حقيقياً في جدول الطبيب فور التأكيد.', { h: 46, color: pal.amber, iconName: 'alert' })}
    ${btn(16, 552, 152, 40, 'تعديل الاختيار', pal, { kind: 'ghost', def, size: 10.5 })}
    ${U.scopeNote(pal, 176, 552, 168, 'لا مدفوعات داخل التطبيق', { h: 40, color: pal.teal, iconName: 'shield' })}
    ${btn(16, 626, 328, 46, 'تأكيد الحجز', pal, { kind: 'primary', def, size: 12.5 })}
    ${tMid(180, 686, 'زر التأكيد بالكامل فوق شريط التنقل العائم — لا تغطية', { size: 8, color: pal.green, weight: 700 })}
  `;
}

function appointments(pal, def) {
  return `
    ${U.head(pal, 'مواعيدي', 'مواعيد مؤكدة وسجل زيارات من الخادم')}
    <rect x="16" y="138" width="328" height="40" rx="13" fill="${pal.card}" stroke="${pal.border}"/>
    <rect x="170" y="142" width="170" height="32" rx="10" fill="url(#${def}-brand)"/>
    ${tMid(255, 163, 'القادمة', { size: 9.6, color: '#FFFFFF', weight: 800 })}
    ${tMid(93, 163, 'السابقة', { size: 9.6, color: pal.sub, weight: 650 })}
    <rect x="16" y="188" width="328" height="160" rx="20" fill="${pal.card}" stroke="${pal.border}"/>
    ${pill(240, 202, 92, 22, 'مؤكد', pal, { bg: pal.greenSoft, fg: pal.green, size: 8 })}
    ${t(330, 232, 'Dr. Aya El-Banna', { size: 12.5, color: pal.text, weight: 820 })}
    ${t(330, 250, 'القلب والأوعية الدموية', { size: 8.8, color: pal.sub })}
    ${t(330, 268, 'Giza Specialist Hospital', { size: 8.6, color: pal.sub })}
    ${U.infoRow(pal, 28, 284, 304, 'الموعد', 'جمع 23 أكت 2026 • 1:00 م', { iconName: 'clock', h: 40 })}
    ${btn(28, 232, 88, 30, 'عرض QR', pal, { kind: 'ghost', def, size: 9 })}
    <rect x="16" y="360" width="328" height="188" rx="20" fill="${pal.card}" stroke="${pal.border}"/>
    ${t(330, 388, 'رمز الحضور', { size: 11.5, color: pal.text, weight: 800 })}
    ${t(330, 406, 'يُولَّد من الخادم عند العرض فقط', { size: 8.4, color: pal.sub })}
    ${qrDemo(pal, 34, 386, 108)}
    ${t(300, 424, 'المرجع', { size: 8, color: pal.muted })}
    ${t(300, 442, 'PO-••••••••', { size: 10, color: pal.text, weight: 800 })}
    ${pill(242, 458, 90, 22, 'DEMO فقط', pal, { bg: pal.amberSoft, fg: pal.amber, size: 7.8 })}
    ${t(300, 486, 'غير قابل للمسح في العرض التصميمي', { size: 7.8, color: pal.muted })}
    ${U.appointmentRow(pal, 16, 562, 328, 88, { time: '10:30', title: 'Dr. Salma Kamel', meta: 'طب الأسرة • Al-Shifa • مكتمل', status: 'مكتملة', statusColor: pal.blue, actionLabel: 'التقرير' })}
    ${tMid(180, 668, 'القائمة تظهر مواعيد الحساب الحالي فقط (?mine=true)', { size: 8, color: pal.muted })}
  `;
}

function assistant(pal, def) {
  return `
    ${U.head(pal, 'المساعد الطبي', 'وضع المريض • يبحث في كل المستشفيات', { badge: 'كل المستشفيات', badgeW: 108 })}
    ${U.chatBubble(pal, 94, 142, 250, ['أريد موعد قلب في الجيزة يوم 23 أكتوبر', 'يفضّل بعد الظهر'], 'user')}
    ${U.chatBubble(pal, 16, 220, 280, ['وجدت Dr. Aya El-Banna في Giza Specialist Hospital', 'متاح 1:00 م و 1:25 م — 25 دقيقة للاستشارة'], 'assistant')}
    <rect x="16" y="302" width="328" height="212" rx="20" fill="${pal.card}" stroke="${pal.border}"/>
    ${pill(232, 316, 100, 22, 'بانتظار تأكيدك', pal, { bg: pal.amberSoft, fg: pal.amber, size: 8 })}
    ${t(330, 342, 'بطاقة حجز مقترحة', { size: 11.5, color: pal.text, weight: 820 })}
    ${U.infoRow(pal, 28, 354, 304, 'المستشفى', 'Giza Specialist Hospital', { h: 36 })}
    ${U.infoRow(pal, 28, 396, 304, 'الطبيب', 'Dr. Aya El-Banna', { h: 36 })}
    ${U.infoRow(pal, 28, 438, 304, 'الموعد', 'جمع 23 أكت • 1:00 م', { h: 36 })}
    ${btn(176, 482, 168, 34, 'تأكيد الحجز', pal, { kind: 'primary', def, size: 10 })}
    ${btn(28, 482, 136, 34, 'تعديل', pal, { kind: 'ghost', def, size: 10 })}
    ${U.chatBubble(pal, 16, 528, 280, ['لن يُحجز أي موعد قبل ضغطك على تأكيد الحجز.'], 'assistant')}
    <rect x="16" y="588" width="328" height="44" rx="22" fill="${pal.card}" stroke="${pal.border}"/>
    ${icon('plus', 28, 602, 16, pal.muted)}
    ${t(310, 615, 'اكتب سؤالك الطبي أو التنظيمي…', { size: 9.2, color: pal.muted })}
    <circle cx="320" cy="610" r="17" fill="url(#${def}-brand)"/>
    ${icon('wave', 313, 603, 14, '#FFFFFF')}
    ${tMid(180, 650, 'المساعد لا يقدّم تشخيصاً — للطوارئ اتصل برقم المستشفى', { size: 7.8, color: pal.muted })}
  `;
}

const FRAMES = [
  { caption: 'الرئيسية — Patient home', body: home, nav: NAV, active: 0 },
  { caption: 'دليل الأطباء — All hospitals', body: directory, nav: NAV, active: 1 },
  { caption: 'الحجز 1 — اختيار الموعد', body: booking1, nav: NAV, active: 1 },
  { caption: 'الحجز 2 — المراجعة والتأكيد', body: booking2, nav: NAV, active: 1 },
  { caption: 'مواعيدي + QR', body: appointments, nav: NAV, active: 2 },
  { caption: 'المساعد — Cross-hospital', body: assistant, nav: NAV, active: 3 },
];

function run() {
  ['light', 'dark'].forEach((theme) => {
    mobileBoard({
      file: `mobile_01_patient_${theme}.svg`,
      title: 'رحلة المريض',
      subtitle: 'Patient journey — directory, two-step booking, QR pass, cross-hospital AI',
      theme,
      roleNote: 'المريض لا يرى أي إجراءات موظفين: الحجز متاح من كل المستشفيات، وزر التأكيد فوق شريط التنقل العائم.',
      frames: FRAMES.map((f) => ({ ...f, role: 'مريض' })),
    });
  });
}

module.exports = { run };
