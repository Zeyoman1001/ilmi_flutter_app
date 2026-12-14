/// Repository contracts. Screens depend only on these interfaces, so the app
/// is independent of the backend: each has an in-memory mock (data/mock) and,
/// where the backend exposes endpoints, an HTTP implementation (data/api).
library;

import '../../core/utils/lookups.dart';
import '../models/auth_models.dart';
import '../models/content_models.dart';
import '../models/family_models.dart';
import '../models/notification_models.dart';
import '../models/support_models.dart';
import '../models/user_models.dart';

/// Backend: AuthController + QuickLoginController (api/auth).
abstract class AuthRepository {
  /// UC003 step 1-4: validates credentials and emails an OTP.
  Future<OtpRequested> login(String email, String password);

  /// UC003 step 5: returns the session.
  Future<Session> verifyLoginOtp(String email, String code, {String? deviceId});

  /// UC002: validates data and emails an OTP.
  Future<OtpRequested> requestRegistration(RegistrationData data);

  /// UC002: creates the account; the server emails a generated password.
  /// No session is returned - the user then signs in.
  Future<Registered> verifyRegistration(String email, String code);

  /// UC002 ALT003/ALT004: complete profile after Google/Apple; returns a session.
  Future<Session> registerExternal(RegistrationData data, {String? deviceId});

  /// UC003 ALT001.
  Future<Session> loginExternal(ExternalProvider provider, String idToken, {String? deviceId});

  Future<OtpRequested> resendOtp(OtpPurpose purpose, String email);

  /// UC005.
  Future<void> forgotPassword(String email);
  Future<void> resetPassword(String email, String code, String newPassword);

  /// UC008 (also revokes Quick Login - BR03).
  Future<void> changePassword(String currentPassword, String newPassword);

  /// UC006.
  Future<void> logout();

  // ---- UC004 Quick Login: device key-pair challenge (ES256) ----
  Future<void> registerQuickLogin({required String deviceId, required String publicKey});
  Future<void> disableQuickLogin(String deviceId);
  Future<String> quickLoginChallenge(String deviceId);
  Future<Session> quickLogin({required String deviceId, required String challenge, required String signature});
}

/// Backend: MeController (api/me).
abstract class ProfileRepository {
  Future<UserProfile> getMe();
  Future<UserProfile> updateMe(UpdateProfileRequest request);
  Future<UserSettings> getSettings();
  Future<UserSettings> updateSettings(UserSettings settings);
  Future<List<DisabilityType>> getAccessibilityNeeds();
  Future<List<DisabilityType>> updateAccessibilityNeeds(List<int> disabilityTypeIds);

  /// UC015 self-unlink. No backend endpoint yet.
  Future<void> selfUnlink();
}

/// Backend: LookupsController (api/lookups). Countries: api/lookups/countries (Platform; the app keeps DDL03 locally).
abstract class LookupRepository {
  Future<List<DisabilityType>> disabilityTypes();
}

/// Backend: FamilyController (api/family) - list and Add Dependent (UC013).
/// QR linking (UC014) and unlinking (UC016) have no endpoints yet.
abstract class FamilyRepository {
  Future<List<Dependent>> dependents();

  /// Sends the code to the dependent's email. Calling it again re-sends.
  Future<OtpRequested> requestAddDependent(AddDependentRequest request);
  Future<Dependent> verifyAddDependent(AddDependentRequest request, String code);
  Future<Dependent> linkByQrCode(String qrCode);
  Future<void> unlink(String dependentUserId);
}

/// UC009 / UC010 / UC018. Backend: Cms module (api/explore, api/updates,
/// api/events/upcoming, api/pages). There is no Home aggregate endpoint.
abstract class ContentRepository {
  Future<HomeContent> home();
  Future<List<EventItem>> whatsOn(EventPeriod period);
  Future<List<UpdateItem>> updates(UpdatesFilter filter);
  Future<UpdateItem> update(String id);
  Future<List<Exhibition>> exhibitions(ExhibitionFilter filter);
  Future<Exhibition> exhibition(String id);

  /// Static page by key (e.g. `terms`, `privacy`, `about`).
  Future<ContentPage> page(String pageKey);
}

/// UC020. Backend: NotificationsController (api/notifications).
abstract class NotificationRepository {
  Future<List<AppNotification>> list();
  Future<int> unreadCount();
  Future<void> markRead(String id);
  Future<void> delete(String id);
  Future<void> clearAll();
}

/// UC019. Backend: SupportController (api/support). [submit] returns the
/// 5-digit ticket number.
abstract class SupportRepository {
  /// DDL01 "type of inquiry" options.
  Future<List<LocalizedItem>> ticketTypes();
  Future<String> submit(TicketRequest ticket);
}
