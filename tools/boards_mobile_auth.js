const { P, t, tLeft, tMid, icon, card, pill, btn, mobileBoard } = require('./mockup_lib');
const U = require('./mockup_ui');

function hero(pal, def) {
  return `
    ${tMid(180, 62, 'PulseOps', { size: 24, color: pal.text, weight: 900 })}
    ${tMid(180, 80, 'SMART HOSPITAL OPERATIONS', { size: 7.6, color: pal.teal, weight: 800, letter: 2.1 })}
    <rect x="20" y="104" width="320" height="238" rx="26" fill="url(#${def}-hero)"/>
    <circle cx="306" cy="142" r="74" fill="#18D9FF" opacity=".16"/>
    <circle cx="56" cy="330" r="86" fill="#19D7C5" opacity=".12"/>
    ${pill(224, 124, 98, 24, 'منصة 2026', pal, { bg: 'rgba(255,255,255,.16)', fg: '#FFFFFF', size: 8.4 })}
    ${t(322, 186, 'شغّل مستشفاك', { size: 20, color: '#FFFFFF', weight: 900 })}
    ${t(322, 210, 'بذكاء واحد', { size: 20, color: '#FFFFFF', weight: 900 })}
    ${t(322, 234, 'حجز • طوابير • تحليلات • مساعد طبي', { size: 9, color: 'rgba(255,255,255,.78)' })}
    ${btn(182, 268, 140, 42, 'ابدأ مجاناً', pal, { kind: 'glass', def, size: 11.5 })}
    ${btn(20, 268, 140, 42, 'دخول', pal, { kind: 'dark', def, size: 11.5 })}
    <rect x="20" y="364" width="320" height="118" rx="20" fill="${pal.card}" stroke="${pal.border}"/>
    ${icon('calendar', 306, 380, 16, pal.teal)}
    ${t(294, 414, 'احجز في 6 مستشفيات', { size: 10.5, color: pal.text, weight: 750 })}
    ${t(294, 430, 'دليل موحّد لكل الأطباء والتخصصات', { size: 8.6, color: pal.sub })}
    ${t(294, 446, '97 طبيباً في الكتالوج التجريبي', { size: 8.4, color: pal.teal, weight: 700 })}
    ${icon('list', 306, 468, 16, pal.blue)}
    ${t(294, 502, 'طابور مباشر', { size: 10.5, color: pal.text, weight: 750 })}
    ${t(294, 518, 'تذكرة رقمية وتحديث لحظي من الخادم', { size: 8.6, color: pal.sub })}
    ${U.scopeNote(pal, 20, 500, 320, 'كل الأرقام في التشغيل الحقيقي تأتي من الـ API — لا بيانات وهمية.', { h: 44 })}
    <rect x="20" y="560" width="320" height="66" rx="18" fill="${pal.card2}" stroke="${pal.border}"/>
    ${icon('shield', 308, 578, 16, pal.blue)}
    ${t(290, 592, 'وضع تجربة محمي', { size: 10.5, color: pal.text, weight: 750 })}
    ${t(290, 608, 'حسابات دخول سريع مقيدة بصلاحيات حقيقية', { size: 8.4, color: pal.sub })}
    ${tMid(180, 660, 'Web • Android APK • Windows', { size: 8.6, color: pal.muted, weight: 650 })}
    ${tMid(180, 678, 'PulseOps Healthcare OS', { size: 8, color: pal.muted })}
  `;
}

function login(pal, def) {
  return `
    <circle cx="180" cy="54" r="20" fill="url(#${def}-brand)"/>
    ${tMid(180, 60, 'OS', { size: 13, color: '#FFFFFF', weight: 900 })}
    ${tMid(180, 96, 'تسجيل الدخول الموحد', { size: 18, color: pal.text, weight: 880 })}
    ${tMid(180, 114, 'دخول واحد لكل الأدوار والمستشفيات', { size: 9.2, color: pal.sub })}
    <rect x="16" y="134" width="328" height="286" rx="22" fill="${pal.card}" stroke="${pal.border}"/>
    ${U.fieldBox(pal, 32, 178, 296, 46, 'البريد الإلكتروني', 'user', 'name@hospital.com')}
    ${U.fieldBox(pal, 32, 248, 296, 46, 'كلمة المرور', 'lock', '••••••••')}
    ${tLeft(32, 314, 'نسيت كلمة المرور؟', { size: 9.2, color: pal.teal, weight: 700 })}
    ${btn(32, 336, 296, 46, 'تسجيل الدخول', pal, { kind: 'primary', def, size: 12 })}
    <rect x="16" y="434" width="328" height="212" rx="22" fill="${pal.card}" stroke="${pal.border}"/>
    ${t(330, 460, 'حسابات تجربة محمية', { size: 11, color: pal.text, weight: 800 })}
    ${t(330, 476, 'تظهر فقط عند تفعيل وضع التجربة — كلمات مرور مشفرة', { size: 8.2, color: pal.muted })}
    ${U.personRow(pal, 28, 490, 304, 46, { name: 'Sara Ahmed', sub: 'مريض — patient.sara@pulseops.dev', pillLabel: 'مريض', actionLabel: null })}
    ${U.personRow(pal, 28, 542, 304, 46, { name: 'Dr. Aya El-Banna', sub: 'طبيب — Giza Specialist Hospital', pillLabel: 'طبيب', pillColor: pal.blue, avatarColor: pal.blue })}
    ${U.personRow(pal, 28, 594, 304, 46, { name: 'Hazem Nabil', sub: 'استقبال — Giza Specialist Hospital', pillLabel: 'استقبال', pillColor: pal.purple, avatarColor: pal.purple })}
    ${tMid(180, 676, 'متابعة تعني موافقتك على سياسة الاستخدام الطبي', { size: 7.8, color: pal.muted })}
  `;
}

function permStep1(pal, def) {
  return `
    ${U.closeX(344, 52, pal.sub)}
    ${pill(16, 40, 106, 24, 'الخطوة 1 من 2', pal, { bg: pal.blueSoft, fg: pal.blue, size: 8.4 })}
    ${t(344, 104, 'أذونات PulseOps', { size: 19, color: pal.text, weight: 880 })}
    ${t(344, 122, 'نشرح السبب أولاً، ثم تمنح الإذن بنفسك.', { size: 9.4, color: pal.sub })}
    <rect x="16" y="146" width="328" height="132" rx="20" fill="${pal.card}" stroke="${pal.border}"/>
    <rect x="300" y="162" width="30" height="30" rx="10" fill="${pal.amberSoft}"/>
    ${icon('bell', 307, 169, 16, pal.amber)}
    ${t(288, 184, 'الإشعارات', { size: 12, color: pal.text, weight: 800 })}
    ${t(288, 202, 'تنبيهك عند تأكيد الحجز واقتراب الموعد', { size: 8.8, color: pal.sub })}
    ${t(288, 218, 'واقتراب دورك في الطابور. لا إعلانات.', { size: 8.8, color: pal.sub })}
    ${pill(28, 236, 96, 22, 'اختياري', pal, { bg: pal.card2, fg: pal.sub, size: 8 })}
    <rect x="16" y="290" width="328" height="150" rx="20" fill="${pal.card}" stroke="${pal.border}"/>
    <rect x="300" y="306" width="30" height="30" rx="10" fill="${pal.tealSoft}"/>
    ${icon('wave', 307, 313, 16, pal.teal)}
    ${t(288, 328, 'الميكروفون', { size: 12, color: pal.text, weight: 800 })}
    ${t(288, 346, 'يُستخدم فقط عند ضغط زر الإدخال الصوتي', { size: 8.8, color: pal.sub })}
    ${t(288, 362, 'لتحويل كلامك إلى نص داخل المساعد الطبي.', { size: 8.8, color: pal.sub })}
    ${t(288, 378, 'لا يعمل في الخلفية ولا يُسجَّل تلقائياً.', { size: 8.8, color: pal.sub })}
    ${pill(28, 400, 130, 22, 'يطلب من المتصفح', pal, { bg: pal.tealSoft, fg: pal.teal, size: 8 })}
    ${U.scopeNote(pal, 16, 452, 328, 'لن يظهر طلب المتصفح قبل ضغطك على زر السماح في الخطوة التالية.', { h: 54, color: pal.blue, iconName: 'shield' })}
    ${btn(16, 620, 328, 46, 'التالي: منح الأذونات الآن', pal, { kind: 'primary', def, size: 12 })}
    ${tMid(180, 684, 'يمكنك التخطي والعودة لاحقاً من الإعدادات', { size: 8.4, color: pal.muted })}
  `;
}

function permStep2(pal, def) {
  return `
    ${U.closeX(344, 52, pal.sub)}
    ${pill(16, 40, 106, 24, 'الخطوة 2 من 2', pal, { bg: pal.blueSoft, fg: pal.blue, size: 8.4 })}
    ${t(344, 104, 'امنح الأذونات', { size: 19, color: pal.text, weight: 880 })}
    ${t(344, 122, 'كل زر يفتح طلب الإذن الحقيقي من المتصفح.', { size: 9.4, color: pal.sub })}
    <rect x="16" y="146" width="328" height="146" rx="20" fill="${pal.card}" stroke="${pal.border}"/>
    ${t(330, 174, 'الإشعارات', { size: 12, color: pal.text, weight: 800 })}
    ${pill(220, 160, 96, 24, 'غير مفعّلة', pal, { bg: pal.amberSoft, fg: pal.amber, size: 8.4 })}
    ${t(330, 196, 'سيسألك المتصفح عن السماح بعد الضغط على الزر.', { size: 8.8, color: pal.sub })}
    ${btn(28, 216, 304, 42, 'السماح بالإشعارات', pal, { kind: 'ghost', def, size: 11 })}
    ${tMid(180, 276, 'لا نستخدم الإشعارات للإعلانات', { size: 8, color: pal.muted })}
    <rect x="16" y="292" width="328" height="176" rx="20" fill="${pal.card}" stroke="${pal.border}"/>
    ${t(330, 320, 'الميكروفون', { size: 12, color: pal.text, weight: 800 })}
    ${pill(216, 306, 100, 24, 'مفعّل', pal, { bg: pal.greenSoft, fg: pal.green, size: 8.4 })}
    ${t(330, 342, 'تم منح الإذن من المتصفح وظهر في أذونات الموقع.', { size: 8.8, color: pal.sub })}
    ${t(330, 358, 'الميكروفون جاهز للإدخال الصوتي.', { size: 8.8, color: pal.sub })}
    ${btn(28, 374, 304, 42, 'إعادة الفحص', pal, { kind: 'ghost', def, size: 11 })}
    ${U.scopeNote(pal, 16, 482, 328, 'عند الحظر يظهر زر إعادة المحاولة مع رابط إعدادات ميكروفون ويندوز.', { h: 54, color: pal.green, iconName: 'check' })}
    ${btn(16, 620, 328, 46, 'لاحقاً', pal, { kind: 'soft', def, size: 12 })}
    ${tMid(180, 684, 'يمكنك تغيير الأذونات في أي وقت من إعدادات المتصفح', { size: 8.4, color: pal.muted })}
  `;
}

function verify(pal, def) {
  return `
    ${U.closeX(344, 52, pal.sub)}
    <circle cx="180" cy="112" r="32" fill="url(#${def}-brand)"/>
    ${icon('check', 166, 98, 28, '#FFFFFF', 1, 2.6)}
    ${tMid(180, 172, 'تحقق من بريدك', { size: 18, color: pal.text, weight: 880 })}
    ${tMid(180, 192, 'أرسلنا رمز تحقق حقيقياً إلى بريدك', { size: 9.2, color: pal.sub })}
    <rect x="16" y="224" width="328" height="150" rx="20" fill="${pal.card}" stroke="${pal.border}"/>
    ${t(330, 252, 'رمز التحقق', { size: 10.5, color: pal.sub, weight: 700 })}
    ${[0, 1, 2, 3, 4, 5].map((i) => `<rect x="${260 - i * 44}" y="272" width="38" height="52" rx="12" fill="${pal.card2}" stroke="${pal.border2}"/>${tMid(279 - i * 44, 304, '—', { size: 16, color: pal.muted, weight: 800 })}`).join('')}
    ${tMid(180, 352, 'الرمز يُولَّد ويُتحقق منه من الخادم', { size: 8.2, color: pal.muted })}
    ${btn(16, 396, 328, 46, 'تأكيد الرمز', pal, { kind: 'primary', def, size: 12 })}
    ${tMid(180, 470, 'لم يصلك الرمز؟ إعادة الإرسال بعد 00:45', { size: 9, color: pal.sub })}
    ${t(344, 510, 'تغيير البريد الإلكتروني', { size: 9.2, color: pal.teal, weight: 700 })}
    ${U.scopeNote(pal, 16, 546, 328, 'لا نعرض رموزاً وهمية — الرمز الفعلي يأتي من خدمة البريد/الرسائل.', { h: 54, color: pal.blue, iconName: 'shield' })}
    ${tMid(180, 660, 'PulseOps — تحقق موحد لكل الأدوار', { size: 8.2, color: pal.muted })}
  `;
}

const FRAMES = [
  { caption: 'الهبوط — Landing', role: 'زائر', auth: true, body: hero },
  { caption: 'تسجيل الدخول — Login', role: 'زائر', auth: true, body: login },
  { caption: 'الأذونات 1 — الشرح', role: 'جميع الأدوار', auth: true, body: permStep1 },
  { caption: 'الأذونات 2 — الطلب الحقيقي', role: 'جميع الأدوار', auth: true, body: permStep2 },
  { caption: 'التحقق — Verify', role: 'زائر', auth: true, body: verify },
];

function run() {
  ['light', 'dark'].forEach((theme) => {
    mobileBoard({
      file: `mobile_00_auth_permissions_${theme}.svg`,
      title: 'المصادقة والأذونات',
      subtitle: 'Auth • Permissions • Verification — full mobile flows',
      theme,
      roleNote: 'كل واجهات الدخول والأذونات: طلب الميكروفون الحقيقي وشرح سببه قبل المنح.',
      frames: FRAMES.map((f) => ({ ...f })),
    });
  });
}

module.exports = { run };
