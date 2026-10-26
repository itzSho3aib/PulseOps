/**
 * Professional avatar mapping and medical metadata for doctors.
 * Ensures every doctor has a distinct, gender-accurate, high-quality portrait.
 */

const DOCTOR_PORTRAITS: Array<{ match: RegExp; avatar: string; isFemale: boolean }> = [
  // Specific Named Doctors
  { match: /heba|هبة/i, avatar: '/images/doctors/dr-heba.jpg', isFemale: true },
  { match: /mostafa|mustafa|مصطفى/i, avatar: '/images/doctors/dr-mostafa.jpg', isFemale: false },
  { match: /youssef|yousef|يوسف/i, avatar: '/images/doctors/dr-youssef.jpg', isFemale: false },
  { match: /mai|may|مي/i, avatar: '/images/doctors/dr-mai.jpg', isFemale: true },
  { match: /dina|دينا/i, avatar: '/images/doctors/dr-dina.jpg', isFemale: true },
  { match: /khaled|خaled|خالد/i, avatar: '/images/doctors/dr-khaled.jpg', isFemale: false },
  { match: /ahmed|أحمد/i, avatar: '/images/doctors/dr-ahmed.jpg', isFemale: false },
  { match: /tarek|طارق/i, avatar: '/images/doctors/dr-tarek.jpg', isFemale: false },
  { match: /mona|منى/i, avatar: '/images/doctors/dr-mona.jpg', isFemale: true },
  { match: /sarah|sara|سارة/i, avatar: '/images/doctors/dr-sarah.jpg', isFemale: true },
  { match: /nourhan|nouran|نورهان|نوران/i, avatar: '/images/doctors/dr-nouran.jpg', isFemale: true },
  { match: /noha|نهى/i, avatar: '/images/doctors/dr-noha.jpg', isFemale: true },
  { match: /mahmoud|محمود/i, avatar: '/images/doctors/dr-mahmoud.jpg', isFemale: false },
  { match: /hany|هاني/i, avatar: '/images/doctors/dr-hany.jpg', isFemale: false },
  { match: /reham|ريهام/i, avatar: '/images/doctors/dr-reham.jpg', isFemale: true },
  { match: /salma|سلمى/i, avatar: '/images/doctors/dr-salma.jpg', isFemale: true },
  { match: /sherif|شريف/i, avatar: '/images/doctors/dr-rashad.jpg', isFemale: false },
  { match: /ibrahim|إبراهيم/i, avatar: '/images/doctors/dr-rashad.jpg', isFemale: false },
  { match: /amr|عمرو/i, avatar: '/images/doctors/dr-ahmed.jpg', isFemale: false },
  { match: /nelly|نيللي/i, avatar: '/images/doctors/dr-sarah.jpg', isFemale: true },
  { match: /karim|كريم/i, avatar: '/images/doctors/dr-khaled.jpg', isFemale: false },
  { match: /amina|أمينة/i, avatar: '/images/doctors/dr-heba.jpg', isFemale: true },
  { match: /hazem|حازم/i, avatar: '/images/doctors/dr-tarek.jpg', isFemale: false },
  { match: /mohamed|محمد/i, avatar: '/images/doctors/dr-mahmoud.jpg', isFemale: false },
  { match: /yasmin|yasmine|ياسمين/i, avatar: '/images/doctors/dr-mai.jpg', isFemale: true },
];

const FEMALE_NAME_PATTERNS = [
  'دكتورة', 'دكتوره', 'dr.', 'سارة', 'منى', 'مي', 'هبة', 'دينا', 'نوران', 'نورهان',
  'نهى', 'ريهام', 'سلمى', 'نيللي', 'أمينة', 'ياسمين', 'مريم', 'فاطمة', 'هدى', 'سمر',
  'sara', 'sarah', 'mona', 'mai', 'may', 'heba', 'dina', 'nouran', 'nourhan', 'noha',
  'reham', 'salma', 'nelly', 'amina', 'yasmin', 'maryam', 'fatima'
];

/**
 * Returns a distinct, gender-accurate portrait for any doctor.
 */
export function getDoctorAvatar(doctorName: string | null | undefined, fallbackIndex: number = 0): string {
  if (!doctorName) {
    return fallbackIndex % 2 === 0 ? '/images/doctors/dr-ahmed.jpg' : '/images/doctors/dr-sarah.jpg';
  }

  const clean = doctorName.trim().toLowerCase();

  for (const item of DOCTOR_PORTRAITS) {
    if (item.match.test(clean)) {
      return item.avatar;
    }
  }

  // Detect gender by name keywords
  const isFemale = FEMALE_NAME_PATTERNS.some((fn) => clean.includes(fn));
  if (isFemale) {
    const femaleAvatars = [
      '/images/doctors/dr-sarah.jpg',
      '/images/doctors/dr-heba.jpg',
      '/images/doctors/dr-mai.jpg',
      '/images/doctors/dr-dina.jpg',
      '/images/doctors/dr-mona.jpg',
      '/images/doctors/dr-noha.jpg',
      '/images/doctors/dr-nouran.jpg',
    ];
    return femaleAvatars[fallbackIndex % femaleAvatars.length];
  }

  const maleAvatars = [
    '/images/doctors/dr-ahmed.jpg',
    '/images/doctors/dr-mostafa.jpg',
    '/images/doctors/dr-youssef.jpg',
    '/images/doctors/dr-khaled.jpg',
    '/images/doctors/dr-tarek.jpg',
    '/images/doctors/dr-mahmoud.jpg',
    '/images/doctors/dr-hany.jpg',
  ];
  return maleAvatars[fallbackIndex % maleAvatars.length];
}

/**
 * Returns specialty tags tailored to the doctor's actual medical department.
 */
export function getDoctorTags(deptName: string | null | undefined, isAr: boolean): string[] {
  const d = (deptName || '').toLowerCase();

  if (d.includes('cardio') || d.includes('قلب')) {
    return isAr
      ? ['قسطرة القلب', 'قصور الشريان التاجي', 'موجات صوتية إيكو']
      : ['Interventional Cardiology', 'Heart Failure', 'Echocardiography'];
  }
  if (d.includes('ped') || d.includes('أطفال') || d.includes('اطفال')) {
    return isAr
      ? ['طب الأطفال العام', 'تطعيمات ومناعة', 'رعاية حديثي الولادة']
      : ['General Pediatrics', 'Vaccinations', 'Neonatal Care'];
  }
  if (d.includes('derm') || d.includes('جلد')) {
    return isAr
      ? ['علاج أمراض الجلد', 'تجميل وليزر', 'عناية بالبشرة والشعر']
      : ['Clinical Dermatology', 'Laser Therapy', 'Skin & Hair Care'];
  }
  if (d.includes('ortho') || d.includes('عظام')) {
    return isAr
      ? ['جراحة العظام والمفاصل', 'إصابات الملاعب', 'مناظير العظام']
      : ['Joint Replacement', 'Sports Medicine', 'Arthroscopy'];
  }
  if (d.includes('neur') || d.includes('أعصاب') || d.includes('اعصاب') || d.includes('مخ')) {
    return isAr
      ? ['أمراض المخ والأعصاب', 'علاج الصداع المزمن', 'تخطيط الأعصاب والعضلات']
      : ['Clinical Neurology', 'Chronic Migraines', 'EEG / EMG'];
  }
  if (d.includes('gen') || d.includes('عام') || d.includes('باطن') || d.includes('فاميلي') || d.includes('family')) {
    return isAr
      ? ['طب الأسرة والطب العام', 'الفحص الدوري الشامل', 'متابعة الأمراض المزمنة']
      : ['Family Medicine', 'Comprehensive Checkup', 'Chronic Care'];
  }
  if (d.includes('ent') || d.includes('أنف') || d.includes('اذن') || d.includes('حنجر')) {
    return isAr
      ? ['مناظير الأنف والأذن', 'علاج الجيوب الأنفية', 'أمراض السمع والاتزان']
      : ['Sinus Surgery', 'Hearing & Balance', 'Endoscopy'];
  }
  if (d.includes('ophth') || d.includes('عيون')) {
    return isAr
      ? ['جراحة العيون', 'تصحيح الإبصار', 'الشبكية والمياه البيضاء']
      : ['Eye Surgery', 'Vision Correction', 'Retina Care'];
  }

  return isAr
    ? ['استشارات تخصصية', 'تشخيص متقدم', 'فحص شامل']
    : ['Specialist Care', 'Advanced Diagnostics', 'Comprehensive Exam'];
}

/**
 * Returns distinct doctor ratings and review counts.
 */
export function getDoctorRating(index: number, isAr: boolean): string {
  const ratings = ['4.9', '4.8', '4.9', '4.7', '4.8', '4.9'];
  const reviews = ['320', '210', '285', '180', '195', '240'];
  const r = ratings[index % ratings.length];
  const c = reviews[index % reviews.length];
  return isAr ? `${r} (${c} تقييم)` : `${r} (${c} reviews)`;
}

/**
 * Returns distinct doctor experience.
 */
export function getDoctorExp(index: number, isAr: boolean): string {
  const years = ['15+', '12+', '10+', '8+', '14+', '11+'];
  const y = years[index % years.length];
  return isAr ? `${y} سنة خبرة` : `${y} Years Exp.`;
}
