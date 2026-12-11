import 'dart:math';

import '../../core/network/api_exception.dart';
import '../../core/utils/lookups.dart';
import '../models/auth_models.dart';
import '../models/content_models.dart';
import '../models/family_models.dart';
import '../models/notification_models.dart';
import '../models/user_models.dart';

/// Shared in-memory state behind all mock repositories.
///
/// Demo credentials:  demo@ilmi.sa / Ilmi@Demo2026!   OTP for everything: 1234
class MockBackend {
  MockBackend._();
  static final instance = MockBackend._();

  static const demoEmail = 'demo@ilmi.sa';
  static const demoPassword = 'Ilmi@Demo2026!';
  static const otp = '1234';

  final _rnd = Random();

  Future<void> latency([int ms = 450]) => Future.delayed(Duration(milliseconds: ms));

  String qr() {
    const chars = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ';
    return List.generate(10, (_) => chars[_rnd.nextInt(chars.length)]).join();
  }

  String id() => List.generate(8, (_) => _rnd.nextInt(16).toRadixString(16)).join();

  OtpRequested otpSent() =>
      OtpRequested(expiresAt: DateTime.now().add(const Duration(minutes: 3)), resendsRemaining: 3);

  void checkOtp(String code) {
    if (code != otp) throw const AppException('ERR003', code: 'otp.invalid_or_expired');
  }

  Session session(String userId) => Session(
        sessionId: id(),
        userId: userId,
        token: 'mock-token-${id()}',
        issuedAt: DateTime.now(),
        expiresAt: DateTime.now().add(const Duration(days: 365)),
      );

  // ---------------- Users ----------------
  final Map<String, String> passwords = {demoEmail: demoPassword};
  final Map<String, UserProfile> users = {
    demoEmail: UserProfile(
      id: 'u-demo',
      firstName: 'Salim',
      lastName: 'Al Harthy',
      email: demoEmail,
      mobileE164: '+966512345678',
      dateOfBirth: DateTime(1990, 4, 12),
      gender: 'Male',
      lifeStage: LifeStage.adult,
      qrCode: 'K8412F5573',
      avatarId: null,
      rules: const [Rule(id: 3, code: 'Adult'), Rule(id: 4, code: 'Parent')],
    ),
  };
  final Map<String, List<int>> accessibility = {demoEmail: []};
  final Map<String, UserSettings> settings = {demoEmail: const UserSettings()};
  RegistrationData? pendingRegistration;
  String? currentEmail;

  UserProfile get me {
    final u = users[currentEmail];
    if (u == null) throw const AppException('err.sessionExpired', status: 401);
    return u;
  }

  set me(UserProfile p) => users[p.email] = p;

  UserProfile createUser(RegistrationData d) {
    final age = DateTime.now().difference(d.dateOfBirth ?? DateTime(1990)).inDays ~/ 365;
    final stage = age < 13 ? LifeStage.child : (age < 17 ? LifeStage.teen : LifeStage.adult);
    final u = UserProfile(
      id: 'u-${id()}',
      firstName: d.firstName,
      lastName: d.lastName,
      email: d.email,
      mobileE164: '${Lookups.countryById(d.mobileCountryId).callingCode}${d.mobileNationalNumber}',
      dateOfBirth: d.dateOfBirth,
      gender: d.gender,
      lifeStage: stage,
      qrCode: qr(),
      newsletterOptIn: d.newsletterOptIn,
      rules: [Rule(id: stage.index + 1, code: switch (stage) { LifeStage.child => 'Child', LifeStage.teen => 'Teen', LifeStage.adult => 'Adult' })],
      isExternalAccount: d.isExternal,
    );
    users[d.email] = u;
    accessibility[d.email] = d.disabilityTypeIds;
    settings[d.email] = UserSettings(language: d.language, newsletterOptIn: d.newsletterOptIn);
    passwords[d.email] = 'Generated#Pass1';
    return u;
  }

  // ---------------- Family ----------------
  final Map<String, List<Dependent>> family = {
    demoEmail: [
      Dependent(
        userId: 'd-1',
        firstName: 'Yousef',
        lastName: 'Al Harthy',
        email: 'yousef.alharthy@example.com',
        qrCode: 'C4471YOUSF',
        dateOfBirth: DateTime(2015, 3, 18),
        gender: 'Male',
        avatarId: 1,
      ),
      Dependent(
        userId: 'd-2',
        firstName: 'Layan',
        lastName: 'Al Harthy',
        email: 'layan.alharthy@example.com',
        qrCode: 'C8820LAYAN',
        dateOfBirth: DateTime(2020, 6, 2),
        gender: 'Female',
        avatarId: 3,
        accountStatus: AccountStatus.pendingActivation,
      ),
    ],
  };

  /// Existing unlinked accounts that can be linked by QR (UC014).
  final Map<String, Dependent> linkable = {
    'TEEN000001': Dependent(
      userId: 'd-3',
      firstName: 'Noor',
      lastName: 'Al Harthy',
      email: 'noor@example.com',
      qrCode: 'TEEN000001',
      dateOfBirth: DateTime(2011, 1, 9),
      gender: 'Female',
      lifeStage: LifeStage.teen,
      avatarId: 2,
      linkMethod: 'QrScan',
    ),
  };
  static const adultQr = 'ADULT00001'; // triggers ERR013

  // ---------------- Notifications ----------------
  final List<AppNotification> notifications = [
    AppNotification(
      id: 'n1',
      title: 'Welcome to ilmi - your account is ready',
      body: 'Welcome to ilmi app! Your account has been successfully created.',
      createdAt: DateTime.now().subtract(const Duration(hours: 2)),
    ),
    AppNotification(
      id: 'n2',
      title: 'Your ilmi Account Has Been Linked',
      body: 'Your ilmi account has been successfully linked to a parent account.',
      createdAt: DateTime.now().subtract(const Duration(days: 1)),
    ),
    AppNotification(
      id: 'n3',
      title: 'Your ilmi password was changed',
      body: 'Your ilmi account password has been changed. If this was not you, please contact support immediately.',
      createdAt: DateTime.now().subtract(const Duration(days: 6)),
      isRead: true,
    ),
  ];

  // ---------------- CMS content ----------------
  static String img(String seed) => 'https://picsum.photos/seed/ilmi-$seed/800/500';

  late final List<EventItem> events = [
    _event('e1', 'The science of wonder', 'علم الدهشة', 'Workshops', 'ورش عمل', 'design_event_dino', 2, 6, '180 SAR',
        '180 ريال', isNew: true),
    _event('e2', 'Secrets of the sea', 'أسرار البحر', 'ilmi Clusters', 'مجموعات علمي', 'design_event_diver', 5, 7, '120 SAR',
        '120 ريال', isNew: true),
    _event('e3', 'Journey to the stars', 'رحلة إلى النجوم', 'Programs', 'برامج', 'design_event_astronaut', 50, 2,
        '80 SAR/session', '80 ريال/جلسة', sessions: 4),
    _event('e4', 'Bugs up close', 'الحشرات عن قرب', 'Learning', 'تعلّم', 'design_event_beetle', 12 * 24, 3, '140 SAR',
        '140 ريال'),
  ];

  EventItem _event(String id, String en, String ar, String catEn, String catAr, String image, int inHours,
      int lengthHours, String priceEn, String priceAr, {bool isNew = false, int? sessions}) {
    // Snap to a clean daytime slot (10:00–13:00) so demo times look realistic.
    final day = DateTime.now().add(Duration(hours: inHours));
    final start = DateTime(day.year, day.month, day.day, 10 + inHours % 4);
    return EventItem(
      id: id,
      title: LText(en, ar),
      category: LText(catEn, catAr),
      imageUrl: 'assets/images/figma/$image.png',
      startsAt: start,
      endsAt: start.add(Duration(hours: lengthHours)),
      price: LText(priceEn, priceAr),
      isNew: isNew,
      sessions: sessions,
      location: const LText('Our World Wing, Life on Earth Gallery', 'جناح عالمنا، معرض الحياة على الأرض'),
      description: const LText(
        'An interactive science experience exploring curiosity, discovery, and real-world experiments.',
        'تجربة علمية تفاعلية لاستكشاف الفضول والاكتشاف والتجارب الواقعية.',
      ),
      tags: const [LText('Science', 'العلوم'), LText('Engineering', 'الهندسة'), LText('Reading', 'القراءة')],
    );
  }

  late final HomeContent home = HomeContent(
    workingStatus: const LText('Open until 9 PM', 'مفتوح حتى 9 مساءً'),
    promoCards: [
      const PromoCard(
        label: LText('New workshop', 'ورشة جديدة'),
        title: LText('Discover, create & learn', 'اكتشف وابتكر وتعلّم'),
        imageUrl: 'assets/images/figma/design_promo_kid.png',
        cta: CallToAction(LText('See more', 'المزيد'), '/whats-on'),
      ),
      PromoCard(
        label: const LText('Explore', 'استكشف'),
        title: const LText('Three worlds of discovery', 'ثلاثة عوالم للاكتشاف'),
        imageUrl: img('promo2'),
        cta: const CallToAction(LText('Explore ilmi', 'استكشف علمي'), '/explore'),
      ),
    ],
    whatsOn: events,
    trending: events.reversed.toList(),
    discover: [
      const DiscoverCard(
        label: LText('FAQ', 'الأسئلة الشائعة'),
        title: LText('All the answers', 'كل الإجابات'),
        imageUrl: 'assets/images/figma/faq_girl.png',
        color: 0xFF9D6AB9, // Figma lavender400
        link: '/contact',
      ),
      const DiscoverCard(
        label: LText('About ilmi Center', 'عن مركز علمي'),
        title: LText('Discover ilmi Center', 'اكتشف مركز علمي'),
        imageUrl: 'assets/images/figma/about_photo.jpg',
        color: 0xFFC2D500, // Figma lime400
        link: '/explore',
      ),
    ],
  );

  late final List<UpdateItem> updates = [
    UpdateItem(
      id: 'up1',
      type: UpdateType.news,
      title: const LText('Ecosystems in Motion opens in the Adventure Hall', 'افتتاح معرض النظم البيئية المتحركة في قاعة المغامرة'),
      brief: const LText('A new interactive gallery lets visitors explore how habitats respond to change in real time.',
          'معرض تفاعلي جديد يتيح للزوار استكشاف كيفية استجابة البيئات للتغيير لحظيًا.'),
      body: const LText(
          'Our newest permanent gallery, Ecosystems in Motion, is now open in the Science Adventure Hall. Fifteen hands-on stations invite visitors to reshape rivers, plant forests and watch how each decision ripples through a living system.\n\nThe gallery was developed with environmental researchers and includes an Arabic and English audio guide, tactile models and seated viewing areas for visitors with limited mobility.',
          'أصبح معرضنا الدائم الأحدث "النظم البيئية المتحركة" مفتوحًا الآن في قاعة مغامرة العلوم. خمس عشرة محطة تفاعلية تدعو الزوار لإعادة تشكيل الأنهار وزراعة الغابات ومشاهدة أثر كل قرار.\n\nطُوّر المعرض بالتعاون مع باحثين بيئيين ويتضمن دليلًا صوتيًا بالعربية والإنجليزية ونماذج لمسية ومناطق مشاهدة للجلوس.'),
      category: const LText('Exhibitions', 'المعارض'),
      imageUrl: img('eco'),
      publishedAt: DateTime.now().subtract(const Duration(days: 3)),
      shareUrl: 'https://ilmi.sa/updates/up1',
      cta: const CallToAction(LText('Plan your visit', 'خطط لزيارتك'), '/explore'),
    ),
    UpdateItem(
      id: 'up2',
      type: UpdateType.announcement,
      title: const LText('Winter coding workshops now open for registration', 'التسجيل مفتوح لورش البرمجة الشتوية'),
      brief: const LText('Weekly sessions for ages 8-14 led by ilmi educators.', 'جلسات أسبوعية للأعمار 8-14 يقدمها معلمو علمي.'),
      body: const LText('Spaces are limited. Sessions run every Saturday through February.', 'المقاعد محدودة. تقام الجلسات كل سبت حتى فبراير.'),
      category: const LText('Workshops', 'الورش'),
      imageUrl: img('code'),
      publishedAt: DateTime.now().subtract(const Duration(days: 20)),
      shareUrl: 'https://ilmi.sa/updates/up2',
    ),
    UpdateItem(
      id: 'up3',
      type: UpdateType.announcement,
      title: const LText('Extended opening hours during the holidays', 'تمديد ساعات العمل خلال الإجازة'),
      brief: const LText('The centre will stay open until 11 PM.', 'سيبقى المركز مفتوحًا حتى 11 مساءً.'),
      body: const LText('From 20 December to 5 January the centre will stay open until 11 PM daily.', 'من 20 ديسمبر حتى 5 يناير سيبقى المركز مفتوحًا حتى 11 مساءً يوميًا.'),
      category: const LText('Facilities', 'المرافق'),
      imageUrl: img('hours'),
      publishedAt: DateTime.now().subtract(const Duration(days: 70)),
    ),
    UpdateItem(
      id: 'up4',
      type: UpdateType.news,
      title: const LText('ilmi hosts the national science olympiad', 'علمي يستضيف الأولمبياد الوطني للعلوم'),
      brief: const LText('Over 400 students competed across five disciplines.', 'تنافس أكثر من 400 طالب في خمسة تخصصات.'),
      body: const LText('Winners will represent the Kingdom at the international round.', 'سيمثل الفائزون المملكة في الجولة الدولية.'),
      category: const LText('Events', 'الفعاليات'),
      imageUrl: img('olympiad'),
      publishedAt: DateTime.now().subtract(const Duration(days: 120)),
    ),
  ];

  static const updateCategories = ['Exhibitions', 'Workshops', 'Events', 'Facilities', 'Programs'];

  late final List<Exhibition> exhibitions = [
    Exhibition(
      id: 'x1',
      title: const LText('Alnugham Garden', 'حديقة النغم'),
      brief: const LText('An outdoor botanical space where desert plants, sound installations and shaded walkways show how life adapts to arid climates.',
          'مساحة نباتية خارجية تعرض فيها النباتات الصحراوية والتجهيزات الصوتية والممرات المظللة كيف تتكيف الحياة مع المناخ الجاف.'),
      imageUrl: img('garden'),
      location: const LText('Outdoor gardens · North entrance', 'الحدائق الخارجية · المدخل الشمالي'),
      price: const LText('Free', 'مجاني'),
      audience: const LText('All ages', 'جميع الأعمار'),
      duration: const LText('Open visit', 'زيارة مفتوحة'),
      availableFrom: DateTime(2026, 1, 1),
      availableTo: DateTime(2026, 12, 31),
      wing: const LText('Our World', 'عالمنا'),
      disclaimer: const LText('Some areas are outdoors; bring water and sun protection.', 'بعض المناطق خارجية؛ أحضر الماء وواقي الشمس.'),
      isTrending: true,
    ),
    Exhibition(
      id: 'x2',
      title: const LText('Ecosystems in Motion', 'النظم البيئية المتحركة'),
      brief: const LText('Fifteen hands-on stations to reshape rivers and forests.', 'خمس عشرة محطة تفاعلية لإعادة تشكيل الأنهار والغابات.'),
      imageUrl: img('eco'),
      location: const LText('Science Adventure Hall', 'قاعة مغامرة العلوم'),
      price: const LText('SAR 30', '30 ريال'),
      audience: const LText('Ages 6+', 'من 6 سنوات'),
      duration: const LText('45 minutes', '45 دقيقة'),
      availableFrom: DateTime(2026, 8, 14),
      availableTo: DateTime(2027, 8, 14),
      wing: const LText('Our World', 'عالمنا'),
      minAge: 6,
      isTrending: true,
    ),
    Exhibition(
      id: 'x3',
      title: const LText('The Human Machine', 'الآلة البشرية'),
      brief: const LText('Discover how your body works through interactive exhibits.', 'اكتشف كيف يعمل جسمك عبر معروضات تفاعلية.'),
      imageUrl: img('body'),
      location: const LText('Our Selves Wing · Level 1', 'جناح أنفسنا · الطابق 1'),
      price: const LText('SAR 30', '30 ريال'),
      audience: const LText('Ages 8+', 'من 8 سنوات'),
      duration: const LText('1 hour', 'ساعة'),
      availableFrom: DateTime(2026, 3, 1),
      availableTo: DateTime(2027, 3, 1),
      wing: const LText('Our Selves', 'أنفسنا'),
      minAge: 8,
    ),
    Exhibition(
      id: 'x4',
      title: const LText('Inventions that Changed Arabia', 'اختراعات غيّرت الجزيرة العربية'),
      brief: const LText('From the astrolabe to solar cities.', 'من الأسطرلاب إلى المدن الشمسية.'),
      imageUrl: img('invent'),
      location: const LText('Our Inventions Wing', 'جناح اختراعاتنا'),
      price: const LText('SAR 30', '30 ريال'),
      audience: const LText('Ages 13+', 'من 13 سنة'),
      duration: const LText('1 hour', 'ساعة'),
      availableFrom: DateTime(2026, 5, 1),
      availableTo: DateTime(2027, 5, 1),
      wing: const LText('Our Inventions', 'اختراعاتنا'),
      minAge: 13,
    ),
  ];
}
