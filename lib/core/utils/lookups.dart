/// Static lookup values from the SRS (section 5).
///
/// The backend has no endpoint for country calling codes yet, so DDL03 is kept
/// locally. Its `id` equals the SRS row number, which is also the seeded
/// `platform.country_calling_codes.id` sent as `mobileCountryId`.
library;

class LocalizedItem {
  const LocalizedItem(this.id, this.nameEn, this.nameAr, {this.code});
  final int id;
  final String nameEn;
  final String nameAr;
  final String? code;
  String name(String lang) => lang == 'ar' ? nameAr : nameEn;
}

class CountryCode {
  const CountryCode(this.id, this.nameEn, this.nameAr, this.callingCode,
      this.minLength, this.maxLength, this.example);
  final int id;
  final String nameEn;
  final String nameAr;
  final String callingCode;
  final int minLength;
  final int maxLength;
  final String example;
  String name(String lang) => lang == 'ar' ? nameAr : nameEn;
}

class Lookups {
  Lookups._();

  /// DDL01 - Ticket type.
  static const ticketTypes = [
    LocalizedItem(1, 'Feedback', 'الملاحظات'),
    LocalizedItem(2, 'Bug Report', 'إبلاغ عن مشكلة تقنية'),
    LocalizedItem(3, 'Inquiry', 'استفسار'),
    LocalizedItem(4, 'Complaints', 'الشكاوى'),
    LocalizedItem(5, 'Other', 'أخرى'),
  ];

  /// DDL02 - Disability types. Fallback only; the live list comes from
  /// GET /api/lookups/disability-types.
  static const disabilityTypes = [
    LocalizedItem(1, 'Unable to Walk', 'عدم القدرة على المشي', code: 'UnableToWalk'),
    LocalizedItem(2, 'Unable to Walk Long Distances', 'عدم القدرة على المشي لمسافات طويلة',
        code: 'UnableToWalkLongDistances'),
    LocalizedItem(3, 'Visual Impairment / Blindness', 'ضعف البصر / العمى',
        code: 'VisualImpairment'),
    LocalizedItem(4, 'Hearing Loss / Deafness', 'فقد حاسة السمع', code: 'HearingLoss'),
  ];

  /// Default country: Saudi Arabia (+966).
  static const defaultCountryId = 1;

  static CountryCode countryById(int id) =>
      countries.firstWhere((c) => c.id == id, orElse: () => countries.first);

  /// DDL03 - Country code.
  static const countries = [
    CountryCode(1, 'Saudi Arabia', 'السعودية', '+966', 9, 9, '5XXXXXXXX'),
    CountryCode(2, 'United Arab Emirates', 'الإمارات', '+971', 9, 9, '5XXXXXXXX'),
    CountryCode(3, 'Kuwait', 'الكويت', '+965', 8, 8, 'XXXXXXXX'),
    CountryCode(4, 'Qatar', 'قطر', '+974', 8, 8, 'XXXXXXXX'),
    CountryCode(5, 'Bahrain', 'البحرين', '+973', 8, 8, 'XXXXXXXX'),
    CountryCode(6, 'Oman', 'عمان', '+968', 8, 8, 'XXXXXXXX'),
    CountryCode(7, 'Yemen', 'اليمن', '+967', 9, 9, 'XXXXXXXXX'),
    CountryCode(8, 'Jordan', 'الأردن', '+962', 9, 9, '7XXXXXXXX'),
    CountryCode(9, 'Lebanon', 'لبنان', '+961', 7, 8, 'XXXXXXXX'),
    CountryCode(10, 'Syria', 'سوريا', '+963', 9, 9, '9XXXXXXXX'),
    CountryCode(11, 'Iraq', 'العراق', '+964', 10, 10, '7XXXXXXXXX'),
    CountryCode(12, 'Palestine', 'فلسطين', '+970', 9, 9, '5XXXXXXXX'),
    CountryCode(13, 'Egypt', 'مصر', '+20', 10, 10, '1XXXXXXXXX'),
    CountryCode(14, 'Sudan', 'السودان', '+249', 9, 9, '9XXXXXXXX'),
    CountryCode(15, 'Libya', 'ليبيا', '+218', 9, 9, '9XXXXXXXX'),
    CountryCode(16, 'Tunisia', 'تونس', '+216', 8, 8, 'XXXXXXXX'),
    CountryCode(17, 'Algeria', 'الجزائر', '+213', 9, 9, 'XXXXXXXXX'),
    CountryCode(18, 'Morocco', 'المغرب', '+212', 9, 9, '6XXXXXXXX'),
    CountryCode(19, 'Mauritania', 'موريتانيا', '+222', 8, 8, 'XXXXXXXX'),
    CountryCode(20, 'Turkey', 'تركيا', '+90', 10, 10, '5XXXXXXXXX'),
    CountryCode(21, 'Pakistan', 'باكستان', '+92', 10, 10, '3XXXXXXXXX'),
    CountryCode(22, 'India', 'الهند', '+91', 10, 10, 'XXXXXXXXXX'),
    CountryCode(23, 'Bangladesh', 'بنغلاديش', '+880', 10, 10, '1XXXXXXXXX'),
    CountryCode(24, 'Sri Lanka', 'سريلانكا', '+94', 9, 9, '7XXXXXXXX'),
    CountryCode(25, 'Nepal', 'نيبال', '+977', 10, 10, '9XXXXXXXXX'),
    CountryCode(26, 'Philippines', 'الفلبين', '+63', 10, 10, '9XXXXXXXXX'),
    CountryCode(27, 'Indonesia', 'إندونيسيا', '+62', 9, 11, '8XXXXXXXXXX'),
    CountryCode(28, 'Malaysia', 'ماليزيا', '+60', 9, 10, '1XXXXXXXXX'),
    CountryCode(29, 'China', 'الصين', '+86', 11, 11, '1XXXXXXXXXX'),
    CountryCode(30, 'Japan', 'اليابان', '+81', 10, 10, 'XXXXXXXXXX'),
    CountryCode(31, 'South Korea', 'كوريا الجنوبية', '+82', 9, 10, '1XXXXXXXXX'),
    CountryCode(32, 'Thailand', 'تايلاند', '+66', 9, 9, 'XXXXXXXXX'),
    CountryCode(33, 'Vietnam', 'فيتنام', '+84', 9, 9, 'XXXXXXXXX'),
    CountryCode(34, 'United Kingdom', 'المملكة المتحدة', '+44', 10, 10, '7XXXXXXXXX'),
    CountryCode(35, 'Ireland', 'أيرلندا', '+353', 9, 9, '8XXXXXXXX'),
    CountryCode(36, 'France', 'فرنسا', '+33', 9, 9, '6XXXXXXXX'),
    CountryCode(37, 'Germany', 'ألمانيا', '+49', 10, 11, '1XXXXXXXXXX'),
    CountryCode(38, 'Italy', 'إيطاليا', '+39', 9, 10, '3XXXXXXXXX'),
    CountryCode(39, 'Spain', 'إسبانيا', '+34', 9, 9, '6XXXXXXXX'),
    CountryCode(40, 'Netherlands', 'هولندا', '+31', 9, 9, '6XXXXXXXX'),
    CountryCode(41, 'Belgium', 'بلجيكا', '+32', 9, 9, '4XXXXXXXX'),
    CountryCode(42, 'Switzerland', 'سويسرا', '+41', 9, 9, '7XXXXXXXX'),
    CountryCode(43, 'Austria', 'النمسا', '+43', 10, 11, '6XXXXXXXXX'),
    CountryCode(44, 'Sweden', 'السويد', '+46', 9, 9, '7XXXXXXXX'),
    CountryCode(45, 'Norway', 'النرويج', '+47', 8, 8, 'XXXXXXXX'),
    CountryCode(46, 'Denmark', 'الدنمارك', '+45', 8, 8, 'XXXXXXXX'),
    CountryCode(47, 'Portugal', 'البرتغال', '+351', 9, 9, '9XXXXXXXX'),
    CountryCode(48, 'Greece', 'اليونان', '+30', 10, 10, '6XXXXXXXXX'),
    CountryCode(49, 'Poland', 'بولندا', '+48', 9, 9, 'XXXXXXXXX'),
    CountryCode(50, 'Russia', 'روسيا', '+7', 10, 10, '9XXXXXXXXX'),
    CountryCode(51, 'Ukraine', 'أوكرانيا', '+380', 9, 9, 'XXXXXXXXX'),
    CountryCode(52, 'United States', 'الولايات المتحدة', '+1', 10, 10, 'XXXXXXXXXX'),
    CountryCode(53, 'Canada', 'كندا', '+1', 10, 10, 'XXXXXXXXXX'),
    CountryCode(54, 'Mexico', 'المكسيك', '+52', 10, 10, 'XXXXXXXXXX'),
    CountryCode(55, 'Brazil', 'البرازيل', '+55', 10, 11, 'XXXXXXXXXXX'),
    CountryCode(56, 'Argentina', 'الأرجنتين', '+54', 10, 10, 'XXXXXXXXXX'),
    CountryCode(57, 'Australia', 'أستراليا', '+61', 9, 9, '4XXXXXXXX'),
    CountryCode(58, 'New Zealand', 'نيوزيلندا', '+64', 8, 10, '2XXXXXXXX'),
    CountryCode(59, 'South Africa', 'جنوب أفريقيا', '+27', 9, 9, 'XXXXXXXXX'),
    CountryCode(60, 'Nigeria', 'نيجيريا', '+234', 10, 10, 'XXXXXXXXXX'),
    CountryCode(61, 'Kenya', 'كينيا', '+254', 9, 9, '7XXXXXXXX'),
    CountryCode(62, 'Ethiopia', 'إثيوبيا', '+251', 9, 9, '9XXXXXXXX'),
    CountryCode(63, 'Ghana', 'غانا', '+233', 9, 9, 'XXXXXXXXX'),
  ];

  /// Static avatars (ASM05). The backend stores `avatarId` but has no list
  /// endpoint and no seed yet - ids here are placeholders.
  static const avatars = [
    LocalizedItem(1, 'Explorer', 'المستكشف'),
    LocalizedItem(2, 'Scholar', 'العالِم'),
    LocalizedItem(3, 'Astronaut', 'رائد الفضاء'),
    LocalizedItem(4, 'Robot', 'الروبوت'),
    LocalizedItem(5, 'Inventor', 'المخترع'),
  ];
}
