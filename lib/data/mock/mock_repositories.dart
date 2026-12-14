import '../../core/network/api_exception.dart';
import '../../core/utils/lookups.dart';
import '../../core/utils/validators.dart';
import '../models/auth_models.dart';
import '../models/content_models.dart';
import '../models/family_models.dart';
import '../models/notification_models.dart';
import '../models/support_models.dart';
import '../models/user_models.dart';
import '../repositories/repositories.dart';
import 'mock_backend.dart';

MockBackend get _db => MockBackend.instance;

class MockAuthRepository implements AuthRepository {
  @override
  Future<OtpRequested> login(String email, String password) async {
    await _db.latency();
    final e = email.trim().toLowerCase();
    if (_db.passwords[e] != password) {
      throw const AppException('ERR006', code: 'auth.invalid_credentials');
    }
    if (_db.users[e]?.accountStatus == AccountStatus.deactivated) {
      throw const AppException('ERR019', code: 'auth.account_inactive');
    }
    return _db.otpSent();
  }

  @override
  Future<Session> verifyLoginOtp(String email, String code, {String? deviceId}) async {
    await _db.latency();
    _db.checkOtp(code);
    final e = email.trim().toLowerCase();
    _db.currentEmail = e;
    return _db.session(_db.users[e]!.id);
  }

  @override
  Future<OtpRequested> requestRegistration(RegistrationData data) async {
    await _db.latency();
    if (_db.users.containsKey(data.email.trim().toLowerCase())) {
      throw const AppException('ERR001', code: 'registration.email_taken');
    }
    _db.pendingRegistration = data;
    return _db.otpSent();
  }

  @override
  Future<Registered> verifyRegistration(String email, String code) async {
    await _db.latency();
    _db.checkOtp(code);
    final d = _db.pendingRegistration!..email = email.trim().toLowerCase();
    final u = _db.createUser(d);
    return Registered(userId: u.id, email: u.email, passwordEmailed: true);
  }

  @override
  Future<Session> registerExternal(RegistrationData data, {String? deviceId}) async {
    await _db.latency();
    final u = _db.createUser(data..email = data.email.toLowerCase());
    _db.currentEmail = u.email;
    return _db.session(u.id);
  }

  @override
  Future<Session> loginExternal(ExternalProvider provider, String idToken, {String? deviceId}) async {
    await _db.latency();
    // Mock: the "token" is the email returned by the fake provider.
    final u = _db.users[idToken];
    if (u == null) {
      throw const AppException('ERR008', code: 'auth.external_login_not_registered');
    }
    _db.currentEmail = u.email;
    return _db.session(u.id);
  }

  @override
  Future<OtpRequested> resendOtp(OtpPurpose purpose, String email) async {
    await _db.latency(250);
    return _db.otpSent();
  }

  @override
  Future<void> forgotPassword(String email) async {
    await _db.latency();
    if (!_db.users.containsKey(email.trim().toLowerCase())) {
      throw const AppException('ERR008', code: 'user.not_found');
    }
  }

  @override
  Future<void> resetPassword(String email, String code, String newPassword) async {
    await _db.latency();
    _db.checkOtp(code);
    _db.passwords[email.trim().toLowerCase()] = newPassword;
  }

  @override
  Future<void> changePassword(String currentPassword, String newPassword) async {
    await _db.latency();
    final e = _db.currentEmail!;
    if (_db.passwords[e] != currentPassword) {
      throw const AppException('ERR006', code: 'auth.invalid_credentials');
    }
    if (currentPassword == newPassword) {
      throw const AppException('ERR018', code: 'password.same_as_current');
    }
    _db.passwords[e] = newPassword;
  }

  @override
  Future<void> logout() async {
    await _db.latency(200);
    _db.currentEmail = null;
  }

  // Quick login: the mock keeps the email per device.
  final Map<String, String> _quick = {};

  @override
  Future<void> registerQuickLogin({required String deviceId, required String publicKey}) async {
    await _db.latency(200);
    _quick[deviceId] = _db.currentEmail!;
  }

  @override
  Future<void> disableQuickLogin(String deviceId) async => _quick.remove(deviceId);

  @override
  Future<String> quickLoginChallenge(String deviceId) async {
    if (!_quick.containsKey(deviceId)) {
      throw const AppException('ERR007', code: 'quick_login.not_registered');
    }
    return 'challenge-${_db.id()}';
  }

  @override
  Future<Session> quickLogin({required String deviceId, required String challenge, required String signature}) async {
    await _db.latency();
    final e = _quick[deviceId];
    if (e == null) throw const AppException('ERR007', code: 'quick_login.not_registered');
    _db.currentEmail = e;
    return _db.session(_db.users[e]!.id);
  }
}

class MockProfileRepository implements ProfileRepository {
  @override
  Future<UserProfile> getMe() async {
    await _db.latency(250);
    return _db.me;
  }

  @override
  Future<UserProfile> updateMe(UpdateProfileRequest r) async {
    await _db.latency();
    _db.me = _db.me.copyWith(firstName: r.firstName, lastName: r.lastName, gender: r.gender, avatarId: r.avatarId);
    return _db.me;
  }

  @override
  Future<UserSettings> getSettings() async => _db.settings[_db.currentEmail] ?? const UserSettings();

  @override
  Future<UserSettings> updateSettings(UserSettings s) async {
    await _db.latency(250);
    _db.settings[_db.currentEmail!] = s;
    _db.me = _db.me.copyWith(marketingEmailsOptIn: s.marketingEmailsOptIn, newsletterOptIn: s.newsletterOptIn);
    return s;
  }

  List<DisabilityType> _types(List<int> ids) => Lookups.disabilityTypes
      .where((t) => ids.contains(t.id))
      .map((t) => DisabilityType(id: t.id, code: t.code ?? '', nameEn: t.nameEn, nameAr: t.nameAr))
      .toList();

  @override
  Future<List<DisabilityType>> getAccessibilityNeeds() async =>
      _types(_db.accessibility[_db.currentEmail] ?? const []);

  @override
  Future<List<DisabilityType>> updateAccessibilityNeeds(List<int> ids) async {
    await _db.latency(250);
    _db.accessibility[_db.currentEmail!] = ids;
    return _types(ids);
  }

  @override
  Future<void> selfUnlink() async {
    await _db.latency();
    _db.me = _db.me.copyWith(isLinkedToParent: false);
  }
}

class MockLookupRepository implements LookupRepository {
  @override
  Future<List<DisabilityType>> disabilityTypes() async => Lookups.disabilityTypes
      .map((t) => DisabilityType(id: t.id, code: t.code ?? '', nameEn: t.nameEn, nameAr: t.nameAr, sortOrder: t.id))
      .toList();
}

class MockFamilyRepository implements FamilyRepository {
  List<Dependent> get _mine => _db.family.putIfAbsent(_db.currentEmail!, () => []);

  void _markParent() {
    final me = _db.me;
    if (!me.isParent) _db.me = me.copyWith(rules: [...me.rules, const Rule(id: 4, code: 'Parent')]);
  }

  void _unmarkParentIfEmpty() {
    final me = _db.me;
    if (_mine.isEmpty) _db.me = me.copyWith(rules: me.rules.where((r) => r.code != 'Parent').toList());
  }

  @override
  Future<List<Dependent>> dependents() async {
    await _db.latency(300);
    return List.of(_mine);
  }

  @override
  Future<OtpRequested> requestAddDependent(AddDependentRequest r) async {
    await _db.latency();
    if (Validators.dependentDob(r.dateOfBirth) == 'ERR011') throw const AppException('ERR011');
    final email = r.email.trim().toLowerCase();
    if (_db.users.containsKey(email) || _db.family.values.expand((l) => l).any((d) => d.email == email)) {
      throw const AppException('ERR024');
    }
    return _db.otpSent();
  }

  @override
  Future<Dependent> verifyAddDependent(AddDependentRequest r, String code) async {
    await _db.latency();
    _db.checkOtp(code);
    final age = Validators.ageOn(r.dateOfBirth!);
    final d = Dependent(
      userId: 'd-${_db.id()}',
      firstName: r.firstName.trim(),
      lastName: r.lastName.trim(),
      email: r.email.trim().toLowerCase(),
      qrCode: _db.qr(),
      dateOfBirth: r.dateOfBirth,
      gender: r.gender,
      lifeStage: age >= 13 ? LifeStage.teen : LifeStage.child,
      disabilityTypeIds: r.disabilityTypeIds,
      accountStatus: AccountStatus.pendingActivation,
    );
    _mine.add(d);
    _markParent();
    return d;
  }

  @override
  Future<Dependent> linkByQrCode(String qrCode) async {
    await _db.latency();
    final code = qrCode.trim().toUpperCase();
    if (code == MockBackend.adultQr) throw const AppException('ERR013');
    if (_mine.any((d) => d.qrCode == code)) throw const AppException('ERR014');
    final d = _db.linkable[code];
    if (d == null) throw const AppException('ERR012');
    _mine.add(d);
    _markParent();
    return d;
  }

  @override
  Future<void> unlink(String id) async {
    await _db.latency();
    _mine.removeWhere((d) => d.userId == id);
    _unmarkParentIfEmpty(); // UC016 BR03
  }
}

class MockContentRepository implements ContentRepository {
  @override
  Future<HomeContent> home() async {
    await _db.latency();
    return _db.home;
  }

  @override
  Future<List<EventItem>> whatsOn(EventPeriod period) async {
    await _db.latency(250);
    final now = DateTime.now();
    final end = switch (period) {
      EventPeriod.today => DateTime(now.year, now.month, now.day + 1),
      EventPeriod.thisWeek => now.add(const Duration(days: 7)),
      EventPeriod.thisMonth => now.add(const Duration(days: 31)),
    };
    return _db.events.where((e) => e.startsAt.isBefore(end)).toList();
  }

  @override
  Future<List<UpdateItem>> updates(UpdatesFilter f) async {
    await _db.latency();
    final now = DateTime.now();
    final q = f.search.trim().toLowerCase();
    return _db.updates.where((u) {
      if (f.types.isNotEmpty && !f.types.contains(u.type)) return false;
      if (f.categories.isNotEmpty && !f.categories.contains(u.category.en)) return false;
      if (q.isNotEmpty && !'${u.title.en} ${u.title.ar} ${u.brief.en}'.toLowerCase().contains(q)) return false;
      final age = now.difference(u.publishedAt).inDays;
      return switch (f.dateRange) {
        'last7' => age <= 7,
        'last30' => age <= 30,
        'last3m' => age <= 90,
        'older' => age > 90,
        _ => true,
      };
    }).toList()
      ..sort((a, b) => b.publishedAt.compareTo(a.publishedAt));
  }

  @override
  Future<UpdateItem> update(String id) async {
    await _db.latency(200);
    return _db.updates.firstWhere((u) => u.id == id);
  }

  @override
  Future<List<Exhibition>> exhibitions(ExhibitionFilter f) async {
    await _db.latency();
    final q = f.search.trim().toLowerCase();
    return _db.exhibitions.where((x) {
      if (q.isNotEmpty && !'${x.title.en} ${x.title.ar} ${x.brief.en}'.toLowerCase().contains(q)) return false;
      final min = x.minAge ?? 0;
      switch (f.ageGroup) {
        case '6-12':
          if (min > 12) return false;
        case '13-16':
          if (min > 16) return false;
      }
      if (f.from != null && x.availableTo != null && x.availableTo!.isBefore(f.from!)) return false;
      if (f.to != null && x.availableFrom != null && x.availableFrom!.isAfter(f.to!)) return false;
      return true;
    }).toList();
  }

  @override
  Future<Exhibition> exhibition(String id) async {
    await _db.latency(200);
    return _db.exhibitions.firstWhere((x) => x.id == id);
  }

  @override
  Future<ContentPage> page(String pageKey) async {
    await _db.latency(200);
    return ContentPage(pageKey: pageKey, en: const {'text': 'Content coming soon.'}, ar: const {'text': 'المحتوى قريبًا.'});
  }
}

class MockNotificationRepository implements NotificationRepository {
  @override
  Future<List<AppNotification>> list() async {
    await _db.latency(300);
    return List.of(_db.notifications)..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<int> unreadCount() async => _db.notifications.where((n) => !n.isRead).length;

  @override
  Future<void> markRead(String id) async {
    final i = _db.notifications.indexWhere((n) => n.id == id);
    if (i >= 0) _db.notifications[i] = _db.notifications[i].copyWith(isRead: true);
  }

  @override
  Future<void> delete(String id) async => _db.notifications.removeWhere((n) => n.id == id);

  /// BR04: "Clear All" removes viewed notifications.
  @override
  Future<void> clearAll() async => _db.notifications.removeWhere((n) => n.isRead);
}

class MockSupportRepository implements SupportRepository {
  @override
  Future<List<LocalizedItem>> ticketTypes() async => Lookups.ticketTypes;

  @override
  Future<String> submit(TicketRequest t) async {
    await _db.latency(700);
    return (10000 + DateTime.now().millisecond * 89 % 90000).toString().padLeft(5, '0');
  }
}
