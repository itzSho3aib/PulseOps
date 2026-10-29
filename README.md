# PulseOps Flutter — Ultra Healthcare Ecosystem (2026)

[![Version](https://img.shields.io/badge/version-2.3.15--build.31-0FA3A3.svg?style=flat-square)](https://github.com/itzSho3aib/PulseOps)
[![Firebase](https://img.shields.io/badge/Firebase-Hosting%20Live-FFCA28.svg?style=flat-square&logo=firebase)](https://pulseops-4ed60.web.app)
[![Flutter](https://img.shields.io/badge/Flutter-3.x%20%7C%20Dart%203-02569B.svg?style=flat-square&logo=flutter)](https://flutter.dev)
[![FastAPI](https://img.shields.io/badge/FastAPI-0.115+-009688.svg?style=flat-square&logo=fastapi)](https://fastapi.tiangolo.com)
[![PostgreSQL](https://img.shields.io/badge/PostgreSQL-16-336791.svg?style=flat-square&logo=postgresql)](https://www.postgresql.org)
[![Paymob](https://img.shields.io/badge/Payments-Paymob%20EGP-0FA3A3.svg?style=flat-square)](https://paymob.com)
[![Platforms](https://img.shields.io/badge/Platforms-Android%20%7C%20Windows%20%7C%20Web-4CAF50.svg?style=flat-square)](https://github.com/itzSho3aib/PulseOps)

منظومة **PulseOps** الطبية المتكاملة لإدارة المستشفيات والعيادات الذكية ورحلة المريض والكوادر الطبية، مبنية بأحدث معايير **Flutter 3 / Dart 3** ومتصلة بنواة السيرفر الحي **FastAPI & PostgreSQL**، مع واجهة مستخدم فائقة الدقة بنظام **Liquid Glass 2026 Refractive Architecture**، ونظام تنقل ودفع مصري بالكامل بالجنيه المصري (EGP) عبر **Paymob Accept** متعدد المنصات (Android APK، Windows Desktop، وWeb Cloud).

---

## 🌐 روابط السيرفر والتشغيل السحابي المباشر (Live Production Access)

المنظومة منشورة سحابياً وتعمل على مدار الساعة:

| المنصة / الخدمة | الرابط المباشر | الوصف |
| :--- | :--- | :--- |
| 🌐 **تطبيق الويب (Firebase Web)** | [https://pulseops-4ed60.web.app/app/](https://pulseops-4ed60.web.app/app/) | واجهة الويب السحابية الرسمية لجميع المستخدمين والكوادر |
| 📲 **تحميل تطبيق الأندرويد (APK)** | [https://pulseops-4ed60.web.app/PulseOps.apk](https://pulseops-4ed60.web.app/PulseOps.apk) | حزمة تثبيت الموبايل الرسمية المحدثة |
| 💻 **مثبت الويندوز (Installer)** | [https://pulseops-4ed60.web.app/PulseOps.exe](https://pulseops-4ed60.web.app/PulseOps.exe) | تطبيق سطح المكتب ذاتي التثبيت لويندوز |
| 🗜️ **حزمة الويندوز المحمولة (ZIP)** | [https://pulseops-4ed60.web.app/PulseOps-Windows.zip](https://pulseops-4ed60.web.app/PulseOps-Windows.zip) | تشغيل ديسكتوب فوري بدون تثبيت |
| 📡 **فحص التحديثات التلقائي** | [https://pulseops-4ed60.web.app/version.json](https://pulseops-4ed60.web.app/version.json) | مانيفست استعلام الإصدارات والتحديثات اللحظية |
| 📖 **دليل السيرفر السحابي للفريق** | [SERVER_AND_CLOUD_GUIDE.md](SERVER_AND_CLOUD_GUIDE.md) | شرح كامل لتشغيل الباك إند ونشر قواعد البيانات سحابياً |

---

## 🌟 الجديد في الإصدار

### 💳 1. منظومة الدفع المحلية المتكاملة بالجنيه المصري (Paymob EGP Engine)
الاعتماد الكامل على العملة الوطنية المصرية (EGP) عبر بوابة **Paymob Egypt** المرخصة رسمياً من البنك المركزي المصري، مع حصر وسائل السداد في 4 قنوات معتمدة وواضحة:
1. **بطاقة بنكية / بطاقة ميزة الوطنية (`MEEZA` / Visa / Mastercard)**:
   * دفع إلكتروني مباشر وآمن بتشفير 256-bit للبطاقات البنكية وبطاقات الدفع الوطنية ميزة.
2. **محافظ الهاتف الذكية (`VODAFONE_CASH` / E-Wallets)**:
   * دعم كامل لشبكات المحافظ الذكية في مصر: **فودافون كاش**، **أورنج كاش**، **اتصالات كاش**، **وي باي (WE Pay)**، و**محفظة CIB الذكية**.
3. **رصيد محفظة التطبيق (`WALLET`)**:
   * سداد لحظي ومباشر من رصيد المريض في محفظة PulseOps مع فحص فوري لكفاية الرصيد قبل تأكيد الحجز.
   * استرداد فوري وتلقائي لكامل المبلغ إلى المحفظة بمجرد إلغاء الموعد دون الحاجة لانتظار دورات التحصيل البنكية.
4. **الدفع عند الاستقبال (`RECEPTION` / `CASH`)**:
   * خيار الحجز المؤكد مع تأجيل سداد رسوم الكشف حتى الحضور الفعلي للعيادة أو الاستقبال (نقداً أو بالبطاقة).
* **إلغاء تام لبوابة Stripe الدولية**: نظراً لعملها بالعملات الأجنبية (USD) وعدم ملاءمتها للمدفوعات المحلية المصرية.
* **استبعاد وسائل الدفع غير المعتمدة**: عدم إدراج فوري أو إنستا باي لضمان حصر التجربة في القنوات البنكية والمحافظ المباشرة.

---

### 🎨 2. هوية بصرية سينمائية ونمط الدارك مود الفائق (Pure OLED Black)
* **الدارك مود الأسود المطلق (`#000000`)**:
  * تحويل كافة خلفيات التطبيق ولوحات التحكم وبطاقات الدفع في الوضع الليلي إلى اللون الأسود الحقيقي OLED Black لتوفير استهلاك بطارية شاشات AMOLED وتقديم تباين بصري استثنائي.
* **تصحيح الهوية اللونية للشعار (`PulseOps Logo`)**:
  * كلمة `Pulse` باللون الأبيض الصافي أو السليت الحديث في الوضع الليلي، مع تمييز `Ops` وخط النبض بالأكوا والتييل الإكلينيكي المشع (`#2DD4CF` / `#0FA3A3`)، والتخلص التام من أي درجات كحلية باهتة أو غير مقروءة على الخلفيات الداكنة.
* **أزرار الأكشن التفاعلية (`Clinical Teal Gradient`)**:
  * تدرج إكلينيكي نقي عالي التباين بزر «متابعة الحجز» و«تأكيد الدفع» مع توهج محيطي مشع (`#0FA3A3` إلى `#14B8B0`).
* **شاشة خطأ 404 مخصصة وفاخرة (`NotFoundScreen`)**:
  * شاشة توجيه تفاعلية زجاجية بنظام 404 مع دعم كامل للغتين العربية والإنجليزية وزر العودة الفورية للرئيسية عند محاولة الدخول إلى أي مسار غير متاح.
* **حماية المحتوى من التداخل مع الدوك العائم (Dock Floating Safety)**:
  * إضافة هوامش سفلية ذكية (`Bottom Safe Clearance`) لكافة الشاشات الطويلة لمنع اختفاء الأزرار أو النماذج خلف شريط التنقل السفلي العائم.
* **عناوين تخصصية متعددة الأسطر**:
  * معالجة القص المبكر للتخصصات وأسماء الأقسام الطويلة (مثل "أمراض القلب والأوعية الدموية") لتظهر كاملة بأناقة عبر سطرين دون قطع بالنقاط.

---

### 👨‍⚕️ 3. حجز الكوادر الطبية وتتبع الدور المباشر (Staff Self-Booking & Live Queue)
* **خصم الكادر 50% تلقائياً**:
  * يتيح للطبيب أو عضو الكادر الطبي حجز كشف لنفسه لدى أي زميل أو عيادة داخل المستشفى مع تطبيق خصم الكادر 50% فورياً، مع الحفاظ الكامل على فصل حساب الطبيب المهني عن ملفه كمرضي.
* **بطاقة تتبع الزيارة في لوحة الطبيب (Staff Visit & Queue Card)**:
  * ظهور بطاقة متقدمة وبارزة أعلى لوحة تحكم الطبيب (`Doctor Dashboard`) وقائمة المواعيد توضح تفاصيل الحجز، العيادة، موعد الزيارة، ورقم الدور في قائمة الانتظار.
* **الوصول الفوري لتذكرة الدخول والمسار**:
  * زر **«تذكرة الدخول والباركود (Check-in Pass)»**: لعرض الـ QR Code الرسمي ورقم الغرفة.
  * زر **«تتبع مسار دورك»**: للانتقال المباشر لشاشة الرحلة العلاجية وتتبع الدور الحقيقي.
  * زر **«إلغاء الحجز»**: لإلغاء الموعد واسترداد المبلغ بضغطة واحدة.

---

### 🛡️ 4. محرك منع الأوفر فلو وحماية الشاشات الصغيرة (Anti-Overflow Shield)
* **اختبارات استجابة شاملة (51 Automated Tests)**:
  * اعتماد حزمة اختبارات شاملة `test/responsive_overflow_test.dart` تفحص استقرار جميع مكونات وواجهات PulseOps عبر أصغر أبعاد الهواتف الذكية (320px، 360px، 390px، و 412px) مع إثبات انعدام أخطاء الـ RenderFlex Overflow بنسبة 100%.

---

## 🏛️ لوحات التحكم المستقلة بحسب الدور الوظيفي

### 🧑‍💼 1. لوحة تحكم المريض (Patient Experience)
* **تذكرة الدور الذكية (Hero Refractive Live Ticket)**:
  * عرض رقم تذكرة الحضور، زمن الانتظار المتوقع، واسم العيادة والطبيب.
* **كارت فحص الدخول الحي (QR Check-in Pass)**:
  * كود وصول رقمي مشفر يُمسح في الاستقبال لتفعيل الدخول دون أي تلامس.
* **المحفظة الرقمية وسجل المعاملات**:
  * رصيد لحظي، خيارات شحن متعددة، واستعراض فواتير الزيارات الطبية.
* **المساعد الطبي الذكي (PulseOps AI)**:
  * فرز سريري ذكي للمساعدة في اختيار التخصص المناسب على مدار 24 ساعة.

### 👨‍⚕️ 2. لوحة تحكم الطبيب والعيادة (Doctor Console)
* **غرفة الفحص المباشر (Clinical Examination Hero)**:
  * متابعة بيانات المريض الحالي، العلامات الحيوية المدخلة من التمريض، ومؤقت زمني للكشف.
* **استدعاء المريض التالي بنقرة واحدة (Call Next Patient)**:
  * تحديث فوري لشاشات الممرات وإشعار هاتف المريض باقتراب دوره.
* **إصدار الروشتات والتحويلات المخبرية**:
  * توثيق رقمي فوري للزيارة وإرسال الخطة العلاجية لملف المريض.

### 🏢 3. مركز العمليات والتوأم الرقمي للإدارة (Admin Command Center)
* **خط التدفق التشغيلي الحي (Live Flow Pipeline)**:
  * إحصائيات لحظية لأعداد المراجعين في كل مرحلة مستخرجة مباشرة من قاعدة البيانات.
* **التوأم الرقمي للعيادات (Digital Twin Floor Grid)**:
  * مراقبة حية لنسب إشغال العيادات والأطباء المتواجدين وأوقات الانتظار.
* **رادار كشف الاختناقات الذكي (AI Bottlenecks Radar)**:
  * تنبيهات مبكرة عند تكدس المرضى في قسم معين واقتراح إعادة توجيه الكوادر.

---

## 🔧 البنية التقنية (Tech Stack)

| الطبقة | التقنية المستخدمة |
| :--- | :--- |
| **تطبيق الواجهة (Frontend)** | Flutter 3.x / Dart 3.x |
| **إدارة الحالة (State Management)** | Flutter Riverpod 2.6+ (StateNotifier & AsyncValue) |
| **التوجيه والملاحة (Navigation)** | GoRouter 17.5+ مع Fluid Page Transitions وشاشة 404 مخصصة |
| **الهوية والتصميم (UI & Design)** | Liquid Glass Refractive Engine + OLED Black Dark Mode |
| **بوابة الدفع (Payments)** | Paymob Egypt API (Cards, Meeza, E-Wallets) بالجنيه المصري (EGP) |
| **خادم الباك إند (Backend Server)** | FastAPI (Python 3.12+ Asynchronous REST API) |
| **قاعدة البيانات (Database)** | PostgreSQL 16 مع Alembic Migrations |
| **الذكاء الاصطناعي (AI Core)** | Google Gemini Pro AI & RAG Knowledgebase |
| **أنظمة النشر والتشغيل** | Android Gradle, Windows CMake/Runner, Web CanvasKit |

---

## 🚀 التشغيل السريع والبناء

### 1. تشغيل المنظومة الكاملة بنقرة واحدة (Database + Backend + Flutter):
اضغط مرتين بالماوس على الملف:
```bat
start_all.bat
```

### 2. البناء الموحد لجميع المنصات (All Platforms Build & Package):
يقوم سكربت البناء بإنتاج نسخة الويب، وتجميع ملف أندرويد APK، وتغليف تطبيق ويندوز كملف تثبيت وملف محمول:
```powershell
powershell -ExecutionPolicy Bypass -File .\build_all.ps1
```
* **Android APK:** يُنتج `dist/PulseOps.apk` جاهزاً للتثبيت المباشر على الهواتف.
* **Windows Installer:** يُنتج `dist/PulseOps.exe` (Self-extracting Installer) و `dist/PulseOps-Windows.zip`.
* **Flutter Web App:** يُبنى في `build/web/` وينشر على السيرفر المحلي.

### 3. تشغيل التطبيق يدوياً عبر الأوامر:
```powershell
# لتشغيل نسخة سطح المكتب (Windows Desktop):
flutter run -d windows

# لتشغيل نسخة الويب (Chrome Web):
flutter run -d chrome

# لتشغيل نسخة الأندرويد (Device / Emulator):
flutter run -d android

# لفحص سلامة الكود والتحليل الساكن:
flutter analyze

# لتشغيل كافة اختبارات الأوفر فلو والاستجابة (51 اختبار):
flutter test test/responsive_overflow_test.dart
```

---

## 👥 حسابات التجربة المعتمدة (Demo Accounts)

جميع الحسابات تستخدم كلمة المرور الموحدة: **`Password@123!`**

| الدور الطبي / الوظيفي | البريد الإلكتروني | الصلاحيات الأساسية |
| :--- | :--- | :--- |
| **مريض (Patient)** | `patient.sara@pulseops.dev` | حجز المواعيد، المحفظة، تتبع الدور، واستشارة الذكاء الاصطناعي |
| **طبيب (Doctor)** | `doctor.youssef@pulseops.dev` | إدارة طابور العيادة، الكشف، الحجز الشخصي بخصم الكادر |
| **استقبال (Reception)** | `reception.karim@pulseops.dev` | تسجيل حضور المرضى، تحصيل الرسوم، وإصدار التذاكر |
| **تمريض (Nurse)** | `nurse.huda@pulseops.dev` | تسجيل العلامات الحيوية وتجهيز المرضى للكشف |
| **مدير مستشفى (Hospital Admin)** | `admin.alshifa@pulseops.dev` | لوحة العمليات، التوأم الرقمي، ومراقبة مؤشرات الأداء |
| **مدير قسم (Department Manager)** | `manager.cardio.alshifa@pulseops.dev` | مراقبة طابور القسم وتوزيع أطباء العيادات |
| **مسؤول النظام (System Admin)** | `sysadmin@pulseops.dev` | التحكم في البنية التحتية، شبكة المستشفيات، وقياسات الـ AI |

---

## 🌐 المستودع الرسمي على GitHub
* **المستودع الرئيسي:** [https://github.com/itzSho3aib/PulseOps](https://github.com/itzSho3aib/PulseOps)
* **الترخيص:** PulseOps Healthcare Systems © 2026. All rights reserved.
