# 🌐 دليل السيرفر والتشغيل السحابي لمنظومة PulseOps
> الدليل التقني الشامل لفريق العمل للمشاركة والوصول إلى كافة خدمات المنظومة (Web, Android, Windows, Cloud Server, & Firebase).

---

## 🚀 1. روابط المنظومة السحابية الحية (Live Production URLs)

تعمل واجهة التطبيق وملفات التحميل حالياً على استضافة **Firebase Hosting** العالمية الرسمية:

| الخدمة / المنصة | الرابط المباشر | الوصف |
| :--- | :--- | :--- |
| 🌐 **تطبيق الويب (Web App)** | [https://pulseops-4ed60.web.app/app/](https://pulseops-4ed60.web.app/app/) | الواجهة السحابية التفاعلية الكاملة لجميع الأدوار الطبية |
| 📲 **تطبيق الأندرويد (Android APK)** | [https://pulseops-4ed60.web.app/PulseOps.apk](https://pulseops-4ed60.web.app/PulseOps.apk) | حزمة التثبيت الرسمية للأندرويد (Release v2.3.15+31) |
| 💻 **مثبت الويندوز (Windows Installer)** | [https://pulseops-4ed60.web.app/PulseOps.exe](https://pulseops-4ed60.web.app/PulseOps.exe) | مثبت ذاتي لسطح المكتب لويندوز 10/11 |
| 🗜️ **حزمة ويندوز محمولة (Portable ZIP)** | [https://pulseops-4ed60.web.app/PulseOps-Windows.zip](https://pulseops-4ed60.web.app/PulseOps-Windows.zip) | تشغيل مباشر بدون تثبيت |
| 📡 **مانيفست التحديث التلقائي (Manifest)** | [https://pulseops-4ed60.web.app/version.json](https://pulseops-4ed60.web.app/version.json) | يكتشف التطبيق التحديثات تلقائياً من خلاله |

---

## 🔥 2. بيانات مشروع Firebase للفريق

- **Project ID:** `pulseops-4ed60`
- **Project Number:** `12381578657`
- **Web App ID:** `1:12381578657:web:a027f2e78339ecaec897e0`
- **لوحة تحكم المشروع (Console):** [https://console.firebase.google.com/project/pulseops-4ed60/overview](https://console.firebase.google.com/project/pulseops-4ed60/overview)

### لإضافة عضو جديد من الفريق إلى مشروع Firebase:
1. يدخل مالك المشروع إلى [Firebase Console Settings](https://console.firebase.google.com/project/pulseops-4ed60/settings/iam).
2. يضغط على **Add member (إضافة عضو)**.
3. يكتب البريد الإلكتروني للمهندس / العضو في الفريق ويمنحه صلاحية **Editor** أو **Owner**.
4. يمكن للعضو حينها استخدام أمر `firebase deploy` للنشر مباشرة من جهازه.

---

## 🛠️ 3. تشغيل خادم الباك إند (FastAPI Backend)

الباك إند مبني بلغة **Python 3.12+ (FastAPI)** مع دعم **WebSockets** للمحادثات الفورية وقاعدة بيانات **PostgreSQL / SQLite**.

### الخيار أ: التشغيل السحابي 24/7 عبر Render.com (مجاني وبدون بطاقة بنكية)
1. سجل الدخول إلى [Render.com](https://render.com) بحساب GitHub.
2. اضغط **New +** واختر **Web Service**.
3. اربط مستودع المشروع: `https://github.com/itzSho3aib/PulseOps`.
4. الإعدادات المطلوبة:
   - **Environment:** `Docker` (أو `Python 3`)
   - **Root Directory:** `backend`
   - **Docker Command / Start Command:** `uvicorn app.main:app --host 0.0.0.0 --port $PORT`
5. أضف المتغيرات البيئية من ملف `.env.example`.
6. سيمنحك Render رابطاً آمناً 24/7 مثل: `https://pulseops-api.onrender.com`.

### الخيار ب: التشغيل المحلي المتكامل عبر Docker Compose
يحتوي المشروع على ملف `docker-compose.yml` جاهز يشغل قاعدة بيانات PostgreSQL 16 + خادم FastAPI + شبكة الـ AI:
```bash
# تشغيل السيرفر وقاعدة البيانات في الخلفية
docker-compose up -d --build

# متابعة السجلات الحية
docker-compose logs -f backend
```

### الخيار ج: التشغيل المباشر عبر Python
```bash
cd backend
python -m venv venv
# تفعيل البيئة (Windows):
.\venv\Scripts\activate
# تثبيت المتطلبات:
pip install -r requirements.txt
# تشغيل السيرفر على البورت 8001:
python -m uvicorn app.main:app --host 0.0.0.0 --port 8001 --reload
```
- توثيق الـ API المباشر (Swagger UI): `http://localhost:8001/docs`

---

## 👥 4. حسابات التجربة والفحص المعتمدة (Demo Logins)

جميع الحسابات التجريبية تستخدم كلمة المرور الموحدة: **`Password@123!`**

| الدور الطبي / الوظيفي | البريد الإلكتروني | الصلاحيات الأساسية |
| :--- | :--- | :--- |
| **مريض (Patient)** | `patient.sara@pulseops.dev` | حجز كشف، محفظة رقمية، دفع إلكتروني، تتبع الدور والرحلة |
| **طبيب (Doctor)** | `doctor.youssef@pulseops.dev` | لوحة الطبيب، استدعاء المرضى، روشتات، حجز شخصي بخصم كادر 50% |
| **استقبال (Reception)** | `reception.karim@pulseops.dev` | فحص باركود الدخول، تحصيل الرسوم، إدارة الطابور الحي |
| **تمريض (Nurse)** | `nurse.huda@pulseops.dev` | تسجيل العلامات الحيوية (Vitals) قبل دخول المريض |
| **مدير مستشفى (Admin)** | `admin.alshifa@pulseops.dev` | التوأم الرقمي للعيادات، نسب الإشغال، ورادار الاختناقات |
| **مدير نظام (System Admin)** | `sysadmin@pulseops.dev` | شبكة المستشفيات المركزية، الصلاحيات، وإعدادات الذكاء الاصطناعي |

---

## 🚢 5. خطوات تحديث وبناء المنظومة ونشرها لايف

عند قيام أي عضو في الفريق بعمل تعديلات جديدة، يتم تحديث المنظومة باتباع الخطوات التالية:

### خطوة 1: بناء وتجميع كافة المنصات
```powershell
# 1. بناء نسخة الويب
flutter build web --release --base-href /app/

# 2. بناء نسخة الويندوز
flutter build windows --release

# 3. بناء تطبيق الأندرويد APK
flutter build apk --release

# 4. تجميع ونقل كافة الملفات إلى مجلد التوزيع dist
powershell -ExecutionPolicy Bypass -File .\update_all_builds.ps1
```

### خطوة 2: نشر التحديثات على استضافة Firebase
```bash
firebase deploy --only hosting
```

### خطوة 3: رفع الكود على GitHub
```bash
git add .
git commit -m "feat: your update message"
git push origin main
```

---
*PulseOps Engineering Team © 2026. Built with Flutter, FastAPI, PostgreSQL, and Firebase.*
