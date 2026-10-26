import os

path = r"D:\pulseops-flutter\lib\features\assistant\providers\assistant_provider.dart"
with open(path, "r", encoding="utf-8") as f:
    text = f.read()

start_marker = "// Determine matching department & real doctor"
end_marker = "// Find earliest valid slot"

start_idx = text.find(start_marker)
end_idx = text.find(end_marker)

assert start_idx != -1 and end_idx != -1 and start_idx < end_idx

new_block = """// Determine matching department & real doctor
      DepartmentModel dept = apptsState.departments.first;
      DoctorModel doc = apptsState.doctors.first;

      // 1. Precise doctor matching by full name or distinct first name
      DoctorModel? matchedDoctor;
      if (lower.contains('نيللي') || lower.contains('nelly')) {
        matchedDoctor = apptsState.doctors.firstWhere(
          (d) => d.id == 'a5c05686-ca00-4f6e-b463-3a9e282f57c4' || d.nameAr.contains('نيللي'),
          orElse: () => apptsState.doctors.firstWhere((d) => d.departmentId == 'pediatrics'),
        );
      } else if (lower.contains('كريم عبد العزيز') || lower.contains('كريم عبدالعزيز') || (lower.contains('كريم') && !lower.contains('نيللي'))) {
        matchedDoctor = apptsState.doctors.firstWhere(
          (d) => d.id == '5db34034-8b8b-4bde-968c-073b131f950b' || d.nameAr.contains('كريم عبد العزيز'),
          orElse: () => apptsState.doctors.firstWhere((d) => d.departmentId == 'orthopedics'),
        );
      } else if (lower.contains('أحمد حسن') || lower.contains('احمد حسن') || lower.contains('ahmed hassan') || lower.contains('أحمد') || lower.contains('احمد')) {
        matchedDoctor = apptsState.doctors.firstWhere(
          (d) => d.nameAr.contains('أحمد حسن'),
          orElse: () => apptsState.doctors.firstWhere((d) => d.departmentId == 'cardiology'),
        );
      } else if (lower.contains('منى زكي') || lower.contains('منى') || lower.contains('mona')) {
        matchedDoctor = apptsState.doctors.firstWhere(
          (d) => d.nameAr.contains('منى'),
          orElse: () => apptsState.doctors.firstWhere((d) => d.departmentId == 'cardiology'),
        );
      } else if (lower.contains('عمرو يوسف') || lower.contains('عمرو') || lower.contains('amr')) {
        matchedDoctor = apptsState.doctors.firstWhere(
          (d) => d.nameAr.contains('عمرو'),
          orElse: () => apptsState.doctors.firstWhere((d) => d.departmentId == 'cardiology'),
        );
      } else if (lower.contains('حازم إمام') || lower.contains('حازم امام') || lower.contains('حازم') || lower.contains('hazem')) {
        matchedDoctor = apptsState.doctors.firstWhere(
          (d) => d.nameAr.contains('حازم'),
          orElse: () => apptsState.doctors.firstWhere((d) => d.departmentId == 'cardiology'),
        );
      } else if (lower.contains('شريف إكرامي') || lower.contains('شريف اكرامي') || lower.contains('شريف') || lower.contains('sherif')) {
        matchedDoctor = apptsState.doctors.firstWhere(
          (d) => d.nameAr.contains('شريف'),
          orElse: () => apptsState.doctors.firstWhere((d) => d.departmentId == 'orthopedics'),
        );
      } else if (lower.contains('خالد الصاوي') || lower.contains('خالد') || lower.contains('khaled')) {
        matchedDoctor = apptsState.doctors.firstWhere(
          (d) => d.nameAr.contains('خالد'),
          orElse: () => apptsState.doctors.firstWhere((d) => d.departmentId == 'orthopedics'),
        );
      } else if (lower.contains('محمد ناجي') || lower.contains('محمد') || lower.contains('naji')) {
        matchedDoctor = apptsState.doctors.firstWhere(
          (d) => d.nameAr.contains('محمد ناجي'),
          orElse: () => apptsState.doctors.firstWhere((d) => d.departmentId == 'orthopedics'),
        );
      } else if (lower.contains('نورهان سعيد') || lower.contains('نورهان') || lower.contains('nourhan')) {
        matchedDoctor = apptsState.doctors.firstWhere(
          (d) => d.nameAr.contains('نورهان'),
          orElse: () => apptsState.doctors.firstWhere((d) => d.departmentId == 'pediatrics'),
        );
      } else if (lower.contains('مي عز الدين') || lower.contains('مي') || lower.contains('mai')) {
        matchedDoctor = apptsState.doctors.firstWhere(
          (d) => d.nameAr.contains('مي'),
          orElse: () => apptsState.doctors.firstWhere((d) => d.departmentId == 'pediatrics'),
        );
      } else if (lower.contains('ياسمين صبري') || lower.contains('ياسمين') || lower.contains('yasmin')) {
        matchedDoctor = apptsState.doctors.firstWhere(
          (d) => d.nameAr.contains('ياسمين'),
          orElse: () => apptsState.doctors.firstWhere((d) => d.departmentId == 'pediatrics'),
        );
      } else if (lower.contains('طارق فهمي') || lower.contains('طارق') || lower.contains('tarek')) {
        matchedDoctor = apptsState.doctors.firstWhere(
          (d) => d.nameAr.contains('طارق'),
          orElse: () => apptsState.doctors.firstWhere((d) => d.departmentId == 'internal'),
        );
      } else if (lower.contains('إبراهيم فوزي') || lower.contains('ابراهيم فوزي') || lower.contains('إبراهيم') || lower.contains('ابراهيم') || lower.contains('ibrahim')) {
        matchedDoctor = apptsState.doctors.firstWhere(
          (d) => d.nameAr.contains('إبراهيم'),
          orElse: () => apptsState.doctors.firstWhere((d) => d.departmentId == 'internal'),
        );
      } else if (lower.contains('مصطفى شعبان') || lower.contains('مصطفى') || lower.contains('mostafa')) {
        matchedDoctor = apptsState.doctors.firstWhere(
          (d) => d.nameAr.contains('مصطفى'),
          orElse: () => apptsState.doctors.firstWhere((d) => d.departmentId == 'internal'),
        );
      } else if (lower.contains('هاني عادل') || lower.contains('هاني') || lower.contains('hany')) {
        matchedDoctor = apptsState.doctors.firstWhere(
          (d) => d.nameAr.contains('هاني'),
          orElse: () => apptsState.doctors.firstWhere((d) => d.departmentId == 'neurology'),
        );
      } else if (lower.contains('هبة مجدي') || lower.contains('هبة') || lower.contains('heba')) {
        matchedDoctor = apptsState.doctors.firstWhere(
          (d) => d.nameAr.contains('هبة'),
          orElse: () => apptsState.doctors.firstWhere((d) => d.departmentId == 'neurology'),
        );
      } else if (lower.contains('أمينة خليل') || lower.contains('امينة خليل') || lower.contains('أمينة') || lower.contains('امينة') || lower.contains('amina')) {
        matchedDoctor = apptsState.doctors.firstWhere(
          (d) => d.nameAr.contains('أمينة'),
          orElse: () => apptsState.doctors.firstWhere((d) => d.departmentId == 'neurology'),
        );
      } else if (lower.contains('سارة منصور') || lower.contains('سارة')) {
        matchedDoctor = apptsState.doctors.firstWhere(
          (d) => d.nameAr.contains('سارة'),
          orElse: () => apptsState.doctors.firstWhere((d) => d.departmentId == 'dermatology'),
        );
      } else if (lower.contains('محمود عبد العزيز') || lower.contains('محمود عبدالعزيز') || lower.contains('محمود')) {
        matchedDoctor = apptsState.doctors.firstWhere(
          (d) => d.nameAr.contains('محمود'),
          orElse: () => apptsState.doctors.firstWhere((d) => d.departmentId == 'dermatology'),
        );
      } else if (lower.contains('دينا فؤاد') || lower.contains('دينا') || lower.contains('dina')) {
        matchedDoctor = apptsState.doctors.firstWhere(
          (d) => d.nameAr.contains('دينا'),
          orElse: () => apptsState.doctors.firstWhere((d) => d.departmentId == 'dermatology'),
        );
      } else if (lower.contains('رامي جمال') || lower.contains('رامي') || lower.contains('ramy')) {
        matchedDoctor = apptsState.doctors.firstWhere(
          (d) => d.nameAr.contains('رامي'),
          orElse: () => apptsState.doctors.firstWhere((d) => d.departmentId == 'dermatology'),
        );
      } else if (lower.contains('سلمى الجوهري') || lower.contains('سلمى') || lower.contains('salma')) {
        matchedDoctor = apptsState.doctors.firstWhere(
          (d) => d.nameAr.contains('سلمى'),
          orElse: () => apptsState.doctors.firstWhere((d) => d.departmentId == 'ophthalmology'),
        );
      } else if (lower.contains('ريهام السيد') || lower.contains('ريهام') || lower.contains('reham')) {
        matchedDoctor = apptsState.doctors.firstWhere(
          (d) => d.nameAr.contains('ريهام'),
          orElse: () => apptsState.doctors.firstWhere((d) => d.departmentId == 'ent'),
        );
      } else if (lower.contains('يوسف الشريف') || lower.contains('يوسف')) {
        matchedDoctor = apptsState.doctors.firstWhere(
          (d) => d.nameAr.contains('يوسف'),
          orElse: () => apptsState.doctors.firstWhere((d) => d.departmentId == 'cardiology'),
        );
      }

      if (matchedDoctor != null) {
        doc = matchedDoctor;
        dept = apptsState.departments.firstWhere(
          (d) => d.id == doc.departmentId,
          orElse: () => apptsState.departments.first,
        );
      } else {
        // Fallback to department keywords
        if (lower.contains('مخ') || lower.contains('أعصاب') || lower.contains('صداع')) {
          dept = apptsState.departments.firstWhere((d) => d.id == 'neurology', orElse: () => apptsState.departments.first);
          doc = apptsState.doctors.firstWhere((d) => d.departmentId == 'neurology', orElse: () => apptsState.doctors.first);
        } else if (lower.contains('قلب') || lower.contains('صدر') || lower.contains('خفقان')) {
          dept = apptsState.departments.firstWhere((d) => d.id == 'cardiology', orElse: () => apptsState.departments.first);
          doc = apptsState.doctors.firstWhere((d) => d.departmentId == 'cardiology', orElse: () => apptsState.doctors.first);
        } else if (lower.contains('عظام') || lower.contains('ركب') || lower.contains('مفصل')) {
          dept = apptsState.departments.firstWhere((d) => d.id == 'orthopedics', orElse: () => apptsState.departments.first);
          doc = apptsState.doctors.firstWhere((d) => d.departmentId == 'orthopedics', orElse: () => apptsState.doctors.first);
        } else if (lower.contains('أطفال') || lower.contains('اطفال') || lower.contains('طفل') || lower.contains('رضيع')) {
          dept = apptsState.departments.firstWhere((d) => d.id == 'pediatrics', orElse: () => apptsState.departments.first);
          doc = apptsState.doctors.firstWhere((d) => d.departmentId == 'pediatrics', orElse: () => apptsState.doctors.first);
        } else if (lower.contains('عيون') || lower.contains('رمد')) {
          dept = apptsState.departments.firstWhere((d) => d.id == 'ophthalmology', orElse: () => apptsState.departments.first);
          doc = apptsState.doctors.firstWhere((d) => d.departmentId == 'ophthalmology', orElse: () => apptsState.doctors.first);
        } else if (lower.contains('جلد') || lower.contains('بشرة')) {
          dept = apptsState.departments.firstWhere((d) => d.id == 'dermatology', orElse: () => apptsState.departments.first);
          doc = apptsState.doctors.firstWhere((d) => d.departmentId == 'dermatology', orElse: () => apptsState.doctors.first);
        } else if (lower.contains('أنف') || lower.contains('انف') || lower.contains('أذن') || lower.contains('اذن') || lower.contains('حنجرة')) {
          dept = apptsState.departments.firstWhere((d) => d.id == 'ent', orElse: () => apptsState.departments.first);
          doc = apptsState.doctors.firstWhere((d) => d.departmentId == 'ent', orElse: () => apptsState.doctors.first);
        } else {
          dept = apptsState.departments.firstWhere((d) => d.id == 'internal', orElse: () => apptsState.departments.first);
          doc = apptsState.doctors.firstWhere((d) => d.departmentId == 'internal', orElse: () => apptsState.doctors.first);
        }
      }

      """

updated_text = text[:start_idx] + new_block + text[end_idx:]
with open(path, "w", encoding="utf-8") as f:
    f.write(updated_text)

print("SUCCESS: assistant_provider.dart updated smoothly!")
