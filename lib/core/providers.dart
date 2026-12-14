import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/api/api_auth_repository.dart';
import '../data/api/api_content_repository.dart';
import '../data/api/api_family_repository.dart';
import '../data/api/api_notification_repository.dart';
import '../data/api/api_profile_repository.dart';
import '../data/api/api_support_repository.dart';
import '../data/mock/mock_repositories.dart';
import '../data/repositories/repositories.dart';
import 'config/app_config.dart';
import 'network/api_client.dart';
import 'services/quick_login_service.dart';
import 'services/social_auth_service.dart';
import 'state/auth_controller.dart';
import 'state/settings_controller.dart';
import 'storage/session_storage.dart';
import 'utils/lookups.dart';

/// Overridden in main() after SharedPreferences.getInstance().
final sharedPrefsProvider = Provider<SharedPreferences>((_) => throw UnimplementedError());

final sessionStorageProvider = Provider((_) => SessionStorage());

/// Current UI language ('en' | 'ar'), read lazily at request time.
String _language(Ref ref) => ref.read(settingsControllerProvider).languageCode;

final apiClientProvider = Provider((ref) => ApiClient(
      ref.watch(sessionStorageProvider),
      onUnauthorized: () => ref.read(authControllerProvider.notifier).onSessionExpired(),
      language: () => _language(ref),
    ));

// ---------------------------------------------------------------------------
// Repositories: the only place that decides mock vs. real backend.
// Default is mock (USE_MOCK=true); --dart-define=USE_MOCK=false uses the API.
// ---------------------------------------------------------------------------
final authRepositoryProvider = Provider<AuthRepository>((ref) =>
    AppConfig.useMock ? MockAuthRepository() : ApiAuthRepository(ref.watch(apiClientProvider)));

final profileRepositoryProvider = Provider<ProfileRepository>((ref) =>
    AppConfig.useMock ? MockProfileRepository() : ApiProfileRepository(ref.watch(apiClientProvider)));

final lookupRepositoryProvider = Provider<LookupRepository>((ref) =>
    AppConfig.useMock ? MockLookupRepository() : ApiLookupRepository(ref.watch(apiClientProvider)));

final familyRepositoryProvider = Provider<FamilyRepository>((ref) => AppConfig.useMock
    ? MockFamilyRepository()
    : ApiFamilyRepository(ref.watch(apiClientProvider), language: () => _language(ref)));

final contentRepositoryProvider = Provider<ContentRepository>((ref) =>
    AppConfig.useMock ? MockContentRepository() : ApiContentRepository(ref.watch(apiClientProvider)));

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) =>
    AppConfig.useMock ? MockNotificationRepository() : ApiNotificationRepository(ref.watch(apiClientProvider)));

final supportRepositoryProvider = Provider<SupportRepository>((ref) =>
    AppConfig.useMock ? MockSupportRepository() : ApiSupportRepository(ref.watch(apiClientProvider)));

/// DDL01 ticket types; falls back to the local SRS list if the call fails.
final ticketTypesProvider = FutureProvider((ref) async {
  try {
    final types = await ref.watch(supportRepositoryProvider).ticketTypes();
    if (types.isNotEmpty) return types;
  } catch (_) {}
  return Lookups.ticketTypes;
});

// Device services
final quickLoginServiceProvider = Provider((_) => QuickLoginService());
final socialAuthServiceProvider = Provider((_) => SocialAuthService());
