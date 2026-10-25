const { P, t, tLeft, tMid, icon, pill, btn, metric, bar, spark, desktopBoard } = require('./mockup_lib');
const { dHead, dCard, dKpi, dTable, dNote } = require('./mockup_desktop_ui');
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
  ['Cairo General Hospital', 'القاهرة', 'Mahmoud Salem'],
  ['Al-Shifa International Hospital', 'القاهرة', 'Ahmed Radwan'],
  ['Nile Medical Center', 'القاهرة', 'Nadia Kawash'],
  ['Alexandria Medical Group', 'الإسكندرية', 'Hossam Hassan'],
  ['Giza Specialist Hospital', 'الجيزة', 'Rania Mostafa'],
  ['Delta Medical Center', 'المنصورة', 'Sherif Kamal'],
];

function nurseBoard(pal, def) {
  const cols = [
    ['في الانتظار', pal.amber, [['Mohammed Ali', '10:25 • 14 د'], ['Fatima Zahra', '10:50 • 9 د'], ['Yousef Kareem', '11:15 • 6 د']]],
    ['تم النداء', pal.blue, [['Noor Abdullah', '11:40 • 3 د'], ['Khalid Saad', '12:05 • 2 د']]],
    ['في الخدمة', pal.teal, [['Sara Ahmed', '10:00 • Dr. Aya'], ['Hana Mostafa', '10:15 • Dr. Salma']]],
  ];
  return `
    ${dHead(pal, 'نظرة عامة على الطابور', 'Mona Ashraf • Giza Specialist Hospital', { badge: 'نطاق المستشفى', badgeW: 100 })}
    ${cols.map(([title, color, rows], i) => {
      const x = i * 254;
      let s = dCard(pal, x, 64, 238, 390, title);
      s += pill(x + 16, 80, 64, 22, String(rows.length), pal, { bg: color + '1F', fg: color, size: 8 });
      rows.forEach((r, j) => {
        const y = 118 + j * 76;
        s += `<rect x="${x + 16}" y="${y}" width="206" height="64" rx="13" fill="${pal.card2}" stroke="${pal.border}"/>`;
        s += `<circle cx="${x + 196}" cy="${y + 24}" r="13" fill="${color}22"/>${icon('user', x + 189, y + 17, 14, color)}`;
        s += t(x + 176, y + 22, r[0], { size: 10, color: pal.text, weight: 750 });
        s += t(x + 176, y + 38, r[1], { size: 8, color: pal.sub });
        s += t(x + 176, y + 52, 'من /queues', { size: 7, color: pal.muted });
      });
      if (rows.length === 0) s += tMid(x + 119, 220, 'لا يوجد', { size: 9, color: pal.muted });
      return s;
    }).join('')}
    ${dNote(pal, 0, 470, 746, 'لا توجد علامات حيوية أو فرز طبي في الـ API الحالي — هذه الشاشة للطابور التشغيلي فقط.', { h: 44, color: pal.amber, iconName: 'alert' })}
    ${dNote(pal, 0, 522, 746, 'كل بطاقة مرتبطة بدور حقيقي؛ لا تُنشأ أسماء أو حالات من الواجهة.', { h: 38, color: pal.teal, iconName: 'shield' })}
  `;
}

function nurseArrivals(pal, def) {
  return `
    ${dHead(pal, 'الوصول والانتظار', 'Giza Specialist Hospital • 7 وصلوا اليوم', { badge: 'نطاق المستشفى', badgeW: 100 })}
    ${dTable(pal, 0, 64, 746, ['الوقت', 'المريض', 'الطبيب', 'الوصول', 'الحالة', ''], [
      ['10:00', 'Sara Ahmed', 'Dr. Aya', '09:52', 'في الخدمة', 'تفاصيل'],
      ['10:25', 'Mohammed Ali', 'Dr. Aya', '10:12', 'منتظر', 'تفاصيل'],
      ['10:50', 'Fatima Zahra', 'Dr. Aya', '10:40', 'منتظر', 'تفاصيل'],
      ['11:15', 'Yousef Kareem', 'Dr. Salma', '11:02', 'منتظر', 'تفاصيل'],
      ['11:40', 'Noor Abdullah', 'Dr. Hassan', '11:31', 'منتظر', 'تفاصيل'],
      ['12:05', 'Khalid Saad', 'Dr. Youssef', '11:58', 'منتظر', 'تفاصيل'],
    ], [80, 180, 120, 80, 120, 80], { rowH: 44, title: 'سجل الوصول اليوم' })}
    ${dNote(pal, 0, 414, 746, 'الحالات تعرض الوصول والانتظار فقط — لا ملاحظات سريرية أو علامات حيوية.', { h: 44, color: pal.amber, iconName: 'alert' })}
    ${dNote(pal, 0, 468, 746, 'الوصول يُسجَّل من الاستقبال أو كشك QR — الممرض يراجع ولا يعدّل موعداً.', { h: 42, color: pal.teal, iconName: 'shield' })}
  `;
}

function managerAnalytics(pal, def) {
  return `
    ${dHead(pal, 'مركز قيادة القسم', 'Walid El-Amri • القلب • Al-Shifa International', { badge: 'نطاق قسم', badgeW: 86 })}
    ${dKpi(pal, 0, 64, 240, 66, { label: 'مواعيد اليوم', value: '18', sub: 'من الخادم', iconName: 'calendar', color: pal.blue })}
    ${dKpi(pal, 253, 64, 240, 66, { label: 'في الطابور', value: '7', sub: 'الآن', iconName: 'users', color: pal.amber })}
    ${dKpi(pal, 506, 64, 240, 66, { label: 'متوسط الانتظار', value: '12 د', sub: 'اليوم', iconName: 'clock', color: pal.purple })}
    ${dKpi(pal, 0, 140, 240, 66, { label: 'القادم 7 أيام', value: '64', sub: 'محجوز', iconName: 'calendar', color: pal.teal })}
    ${dKpi(pal, 253, 140, 240, 66, { label: 'عدم الحضور', value: '6%', sub: '30 يوم', iconName: 'alert', color: pal.amber })}
    ${dKpi(pal, 506, 140, 240, 66, { label: 'إشغال العيادة', value: '82%', sub: 'اليوم', iconName: 'activity', color: pal.green })}
    ${dCard(pal, 0, 224, 746, 108, 'مسار اليوم')}
    ${[['محجوز', '18', pal.blue], ['منتظر', '7', pal.amber], ['تم النداء', '2', pal.purple], ['في الخدمة', '2', pal.teal], ['مكتمل', '7', pal.green]].map(([label, val, color], i) => {
      const x = 730 - (i + 1) * 138 - i * 6;
      return `<rect x="${x}" y="260" width="138" height="56" rx="10" fill="${color}12" stroke="${color}22"/>${tMid(x + 69, 282, val, { size: 15, color, weight: 850 })}${tMid(x + 69, 300, label, { size: 8, color: pal.sub, weight: 600 })}`;
    }).join('')}
    ${dCard(pal, 0, 350, 360, 156, 'مصادر التأخير')}
    ${[['تأخر بدء العيادة', .68, pal.amber], ['ازدحام الاستقبال', .42, pal.purple], ['انتظار نتائج', .27, pal.blue]].map(([label, val, color], i) => {
      const y = 390 + i * 32;
      return `${t(344, y + 8, label, { size: 8.6, color: pal.sub })}${bar(pal, 16, y, 220, 8, val, color)}${tLeft(250, y + 8, Math.round(val * 100) + '%', { size: 8, color: pal.muted })}`;
    }).join('')}
    ${dCard(pal, 376, 350, 370, 156, 'استخدام العيادة بالساعة')}
    ${spark(pal, 392, 394, 338, 72, [20, 35, 30, 55, 70, 62, 84, 76, 58, 40], pal.teal)}
    ${t(730, 486, 'ذروة 11:00 — 84%', { size: 8.4, color: pal.teal, weight: 700 })}
    ${dNote(pal, 0, 522, 746, 'مدير القسم يرى قسمه فقط — لا بيانات أقسام أخرى ولا إدارة على مستوى المستشفى.', { h: 38, color: pal.amber, iconName: 'shield' })}
  `;
}

function managerQueue(pal, def) {
  return `
    ${dHead(pal, 'طابور القسم', 'القلب فقط • عرض إشرافي', { badge: 'عرض فقط', badgeW: 82 })}
    ${dNote(pal, 0, 64, 746, 'هذه الشاشة للعرض فقط. النداء وتحديث الحالة من مكتب الاستقبال أو الطبيب.', { h: 44, color: pal.amber, iconName: 'alert' })}
    ${dKpi(pal, 0, 122, 240, 64, { label: 'في الانتظار', value: '7', sub: 'الآن', iconName: 'users', color: pal.amber })}
    ${dKpi(pal, 253, 122, 240, 64, { label: 'في الخدمة', value: '2', sub: 'عيادات', iconName: 'heart', color: pal.teal })}
    ${dKpi(pal, 506, 122, 240, 64, { label: 'متوسط الانتظار', value: '12 د', sub: 'اليوم', iconName: 'clock', color: pal.purple })}
    ${dTable(pal, 0, 202, 746, ['المريض', 'الطبيب', 'الموعد', 'الانتظار', 'الحالة'], [
      ['Sara Ahmed', 'Dr. Aya', '10:00', '—', 'في الخدمة'],
      ['Mohammed Ali', 'Dr. Aya', '10:25', '14 د', 'منتظر'],
      ['Fatima Zahra', 'Dr. Aya', '10:50', '9 د', 'منتظر'],
      ['Yousef Kareem', 'Dr. Salma', '11:15', '6 د', 'منتظر'],
      ['Noor Abdullah', 'Dr. Hassan', '11:40', '3 د', 'منتظر'],
    ], [190, 150, 100, 100, 130], { rowH: 42, title: 'الطابور الحالي' })}
    ${dNote(pal, 0, 466, 746, 'لا يمكن لمدير القسم تغيير حالة مريض أو إلغاء موعد من هنا.', { h: 42, color: pal.red, iconName: 'lock' })}
    ${dNote(pal, 0, 518, 746, 'البيانات تلقائية النطاق على قسم المدير من الخادم.', { h: 36, color: pal.teal, iconName: 'shield' })}
  `;
}

function adminCommand(pal, def) {
  return `
    ${dHead(pal, 'مركز قيادة المستشفى', 'Ahmed Radwan • Al-Shifa International Hospital', { badge: 'نطاق مستشفى', badgeW: 92 })}
    ${dKpi(pal, 0, 64, 240, 66, { label: 'مواعيد اليوم', value: '42', sub: 'كل الأقسام', iconName: 'calendar', color: pal.blue })}
    ${dKpi(pal, 253, 64, 240, 66, { label: 'في الطوابير', value: '16', sub: 'الآن', iconName: 'users', color: pal.amber })}
    ${dKpi(pal, 506, 64, 240, 66, { label: 'متوسط الانتظار', value: '11 د', sub: 'اليوم', iconName: 'clock', color: pal.purple })}
    ${dKpi(pal, 0, 140, 240, 66, { label: 'القادم 7 أيام', value: '186', sub: 'محجوز', iconName: 'calendar', color: pal.teal })}
    ${dKpi(pal, 253, 140, 240, 66, { label: 'عدم الحضور', value: '5%', sub: '30 يوم', iconName: 'alert', color: pal.amber })}
    ${dKpi(pal, 506, 140, 240, 66, { label: 'أقسام نشطة', value: '6', sub: 'الآن', iconName: 'building', color: pal.green })}
    ${dCard(pal, 0, 224, 746, 108, 'مسار المستشفى اليوم')}
    ${[['محجوز', '42', pal.blue], ['منتظر', '16', pal.amber], ['تم النداء', '4', pal.purple], ['في الخدمة', '5', pal.teal], ['مكتمل', '18', pal.green]].map(([label, val, color], i) => {
      const x = 730 - (i + 1) * 138 - i * 6;
      return `<rect x="${x}" y="260" width="138" height="56" rx="10" fill="${color}12" stroke="${color}22"/>${tMid(x + 69, 282, val, { size: 15, color, weight: 850 })}${tMid(x + 69, 300, label, { size: 8, color: pal.sub, weight: 600 })}`;
    }).join('')}
    ${dCard(pal, 0, 350, 360, 156, 'مصادر التأخير حسب القسم')}
    ${[['القلب', .68, pal.amber], ['الجلدية', .46, pal.purple], ['الأسنان', .31, pal.blue]].map(([label, val, color], i) => {
      const y = 390 + i * 32;
      return `${t(344, y + 8, label, { size: 8.6, color: pal.sub })}${bar(pal, 16, y, 220, 8, val, color)}${tLeft(250, y + 8, Math.round(val * 100) + '%', { size: 8, color: pal.muted })}`;
    }).join('')}
    ${dCard(pal, 376, 350, 370, 156, 'إشغال المستشفى بالساعة')}
    ${spark(pal, 392, 394, 338, 72, [18, 32, 44, 58, 74, 68, 82, 71, 54, 38], pal.teal)}
    ${t(730, 486, 'ذروة 11:00 — 82%', { size: 8.4, color: pal.teal, weight: 700 })}
    ${dNote(pal, 0, 522, 746, 'مدير المستشفى يدير مستشفاه فقط — لا إدارة لشبكة المستشفيات أو صحة المنصة.', { h: 38, color: pal.amber, iconName: 'shield' })}
  `;
}

function adminQueue(pal, def) {
  return `
    ${dHead(pal, 'طابور المستشفى', 'كل الأقسام • Al-Shifa International Hospital', { badge: 'مباشر', badgeW: 72 })}
    ${U.chipRow(pal, 746, 66, ['كل الأقسام', 'القلب', 'الجلدية', 'الأسنان', 'العيون'], 0, 0, 28)}
    ${dKpi(pal, 0, 112, 240, 64, { label: 'في الانتظار', value: '16', sub: 'كل الأقسام', iconName: 'users', color: pal.amber })}
    ${dKpi(pal, 253, 112, 240, 64, { label: 'في الخدمة', value: '5', sub: 'عيادات', iconName: 'heart', color: pal.teal })}
    ${dKpi(pal, 506, 112, 240, 64, { label: 'مكتمل اليوم', value: '18', sub: 'زيارة', iconName: 'check', color: pal.green })}
    ${dTable(pal, 0, 192, 746, ['المريض', 'القسم', 'الطبيب', 'الانتظار', 'الحالة', ''], [
      ['Sara Ahmed', 'القلب', 'Dr. Aya', '—', 'في الخدمة', 'تفاصيل'],
      ['Mohammed Ali', 'القلب', 'Dr. Aya', '14 د', 'منتظر', 'نداء'],
      ['Fatima Zahra', 'القلب', 'Dr. Aya', '9 د', 'منتظر', 'نداء'],
      ['Yousef Kareem', 'الجلدية', 'Dr. Salma', '6 د', 'منتظر', 'نداء'],
      ['Noor Abdullah', 'الأسنان', 'Dr. Hassan', '3 د', 'منتظر', 'نداء'],
    ], [180, 100, 130, 90, 120, 70], { rowH: 44, title: 'الطابور الآن' })}
    ${dNote(pal, 0, 464, 746, 'كل إجراء يُحدّث الطابور عبر API ويظهر للطبيب والممرض والاستقبال فوراً.', { h: 42, color: pal.teal, iconName: 'list' })}
    ${dNote(pal, 0, 512, 746, 'لا يمكن لمدير المستشفى نداء مريض من مستشفى آخر — النطاق من الجلسة.', { h: 36, color: pal.amber, iconName: 'shield' })}
  `;
}

function sysHealth(pal, def) {
  return `
    ${dHead(pal, 'مركز المنصة', 'System Administrator • كل المستشفيات', { badge: 'نطاق المنصة', badgeW: 92 })}
    ${dKpi(pal, 0, 64, 176, 72, { label: 'API', value: 'متصل', sub: 'صحة الخدمة', iconName: 'activity', color: pal.green, size: 14 })}
    ${dKpi(pal, 190, 64, 176, 72, { label: 'قاعدة البيانات', value: 'متصلة', sub: 'PostgreSQL', iconName: 'building', color: pal.green, size: 14 })}
    ${dKpi(pal, 380, 64, 176, 72, { label: 'الطوابير', value: 'مباشر', sub: 'WebSocket', iconName: 'list', color: pal.teal, size: 14 })}
    ${dKpi(pal, 570, 64, 176, 72, { label: 'المساعد', value: 'متاح', sub: 'AI provider', iconName: 'bot', color: pal.blue, size: 14 })}
    ${dTable(pal, 0, 152, 470, ['الحدث', 'النطاق', 'الوقت'], [
      ['تسجيل دخول ناجح', 'مستخدم', 'منذ دقيقتين'],
      ['تحديث طابور', 'Giza', 'منذ 4 دقائق'],
      ['حجز موعد', 'Al-Shifa', 'منذ 7 دقائق'],
      ['تغيير إعداد', 'منصة', 'منذ 12 دقيقة'],
      ['فشل مصادقة', 'API', 'منذ 18 دقيقة'],
    ], [210, 120, 110], { rowH: 40, title: 'آخر أحداث التدقيق' })}
    ${dCard(pal, 486, 152, 260, 214, 'نطاق المنصة')}
    ${t(730, 196, '6 مستشفيات نشطة', { size: 10, color: pal.text, weight: 700 })}
    ${t(730, 218, '97 طبيباً في الكتالوج', { size: 9, color: pal.sub })}
    ${t(730, 240, 'لا إجراءات سريرية', { size: 9, color: pal.amber, weight: 650 })}
    ${t(730, 262, 'لا بيانات مرضى في التدقيق', { size: 9, color: pal.sub })}
    ${pill(502, 286, 92, 24, 'Read only', pal, { bg: pal.blueSoft, fg: pal.blue, size: 8 })}
    ${btn(502, 320, 228, 32, 'فتح شبكة المستشفيات', pal, { kind: 'ghost', def, size: 8.8 })}
    ${dNote(pal, 0, 402, 746, 'كل حالة من /health و/audit-logs — لا تُنشأ بيانات تشغيلية في الواجهة.', { h: 40, color: pal.teal, iconName: 'shield' })}
    ${dNote(pal, 0, 454, 746, 'مدير المنصة لا ينفّذ إجراءات سريرية أو مالية.', { h: 36, color: pal.red, iconName: 'lock' })}
  `;
}

function sysNetwork(pal, def) {
  return `
    ${dHead(pal, 'شبكة المستشفيات', '6 مستشفيات • نطاق المنصة', { badge: 'بديل التوجيه الخاطئ', badgeW: 138 })}
    ${dNote(pal, 0, 64, 746, 'هذه الشاشة بديل عن توجيه «Hospital Mesh» الخاطئ إلى مواعيد المرضى — لا مواعيد ولا مرضى هنا.', { h: 44, color: pal.amber, iconName: 'alert' })}
    ${dTable(pal, 0, 124, 746, ['المستشفى', 'المدينة', 'مدير المستشفى', 'الحالة'], HOSPITALS.map((h) => [h[0], h[1], h[2], 'متصل']), [260, 110, 210, 90], { rowH: 42, title: 'المستشفيات المسجلة' })}
    ${dNote(pal, 0, 420, 746, 'فتح النطاق يعرض المستشفى فقط — بلا مواعيد أو بيانات مرضى.', { h: 42, color: pal.teal, iconName: 'building' })}
    ${dNote(pal, 0, 472, 746, 'لا إجراءات سريرية أو مالية من حساب مدير المنصة.', { h: 38, color: pal.red, iconName: 'lock' })}
    ${dNote(pal, 0, 520, 746, 'الأسماء من كتالوج المستشفيات في الخادم — وليست بيانات وهمية.', { h: 34, color: pal.blue, iconName: 'shield' })}
  `;
}

function run() {
  ['light', 'dark'].forEach((theme) => {
    desktopBoard({
      file: `desktop_04_nurse_${theme}.svg`,
      title: 'سطح مكتب التمريض',
      subtitle: 'Nurse desktop — operational queue board and arrivals review',
      theme,
      roleNote: 'التمريض: طابور ووصول فقط. لا علامات حيوية أو فرز طبي لأن الخادم لا يوفّرها.',
      screens: [
        { caption: 'نظرة عامة على الطابور — Desktop', role: 'ممرض', nav: NURSE_NAV, navActive: 0, body: nurseBoard },
        { caption: 'الوصول والانتظار — Desktop', role: 'ممرض', nav: NURSE_NAV, navActive: 2, body: nurseArrivals },
      ],
    });
    desktopBoard({
      file: `desktop_05_manager_${theme}.svg`,
      title: 'سطح مكتب مدير القسم',
      subtitle: 'Department manager desktop — scoped analytics and view-only queue',
      theme,
      roleNote: 'مدير القسم: تحليلات قسمه فقط، وطابور للعرض دون إجراءات سريرية.',
      screens: [
        { caption: 'قيادة القسم — Desktop', role: 'مدير قسم', nav: MANAGER_NAV, navActive: 0, body: managerAnalytics },
        { caption: 'طابور القسم — View only', role: 'مدير قسم', nav: MANAGER_NAV, navActive: 1, body: managerQueue },
      ],
    });
    desktopBoard({
      file: `desktop_06_admin_${theme}.svg`,
      title: 'سطح مكتب مدير المستشفى',
      subtitle: 'Hospital admin desktop — hospital-wide command and live queue',
      theme,
      roleNote: 'مدير المستشفى: مستشفاه فقط. لا شبكة مستشفيات ولا صحة منصة.',
      screens: [
        { caption: 'مركز القيادة — Desktop', role: 'مدير مستشفى', nav: ADMIN_NAV, navActive: 0, body: adminCommand },
        { caption: 'طابور المستشفى — Desktop', role: 'مدير مستشفى', nav: ADMIN_NAV, navActive: 1, body: adminQueue },
      ],
    });
    desktopBoard({
      file: `desktop_07_system_admin_${theme}.svg`,
      title: 'سطح مكتب مدير المنصة',
      subtitle: 'System admin desktop — platform health, audit, hospital network',
      theme,
      roleNote: 'مدير المنصة: صحة المنصة والشبكة والتدقيق فقط — لا إجراءات سريرية.',
      screens: [
        { caption: 'مركز المنصة — Desktop', role: 'مدير منصة', nav: SYS_NAV, navActive: 0, body: sysHealth },
        { caption: 'شبكة المستشفيات — Desktop', role: 'مدير منصة', nav: SYS_NAV, navActive: 1, body: sysNetwork },
      ],
    });
  });
}

module.exports = { run };
