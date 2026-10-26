path = r"D:\pulseops-flutter\lib\features\assistant\providers\assistant_provider.dart"
with open(path, "r", encoding="utf-8") as f:
    t = f.read()

old_s = "• **الطبيب الأنسب**: **د. كريم عبد العزيز** (استشاري أول أمراض الباطنة والسكري والجهاز الهضمي - تقييم 4.9 ★)."
new_s = "• **الطبيب الأنسب**: **د. طارق فهمي** (استشاري أول أمراض الباطنة والسكري والجهاز الهضمي - تقييم 4.92 ★)."
t = t.replace(old_s, new_s)

old_s2 = "['تأكيد حجز عيادة الباطنة مع د. كريم', 'نصائح لتهدئة المغص', 'مواعيدي']"
new_s2 = "['تأكيد حجز عيادة الباطنة مع د. طارق', 'نصائح لتهدئة المغص', 'مواعيدي']"
t = t.replace(old_s2, new_s2)

old_s3 = "Dr. Karim Abdelaziz"
new_s3 = "Dr. Tarek Fahmy"
t = t.replace(old_s3, new_s3)

with open(path, "w", encoding="utf-8") as f:
    f.write(t)

print("SUCCESS: internal medicine doctor corrected to Dr. Tarek Fahmy")
