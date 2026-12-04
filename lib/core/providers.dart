import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/api/api_auth_repository.dart';
import '../data/api/api_profile_repository.dart';
import '../data/mock/mock_repositories.dart';
import '../data/repositories/repositories.dart';
import 'config/app_config.dart';
import 'network/api_client.dart';
import 'services/quick_login_service.dart';
import 'services/social_auth_service.dart';
import 'state/auth_controller.dart';
import 'storage/session_storage.dart';

/// Overridden in main() after SharedPreferences.getInstance().
final sharedPrefsProvider = Provider<SharedPreferences>((_) => throw UnimplementedError());

final sessionStorageProvider = Provider((_) => SessionStorage());

final apiClientProvider = Provider((ref) => ApiClient(
      ref.watch(sessionStorageProvider),
      onUnauthorized: () => ref.read(authControllerProvider.notifier).onSessionExpired(),
    ));

// ---------------------------------------------------------------------------
// Repositories: the only place that decides mock vs. real backend.
// ---------------------------------------------------------------------------
final authRepositoryProvider = Provider<AuthRepository>((ref) =>
    AppConfig.useMock ? MockAuthRepository() : ApiAuthRepository(ref.watch(apiClientProvider)));

final profileRepositoryProvider = Provider<ProfileRepository>((ref) =>
    AppConfig.useMock ? MockProfileRepository() : ApiProfileRepository(ref.watch(apiClientProvider)));

final lookupRepositoryProvider = Provider<LookupRepository>((ref) =>
    AppConfig.useMock ? MockLookupRepository() : ApiLookupRepository(ref.watch(apiClientProvider)));

// TODO(backend): the Family, Cms, Notifications and Support modules have no
// controllers yet. Add Api* implementations when they ship and switch here.
final familyRepositoryProvider = Provider<FamilyRepository>((_) => MockFamilyRepository());
final contentRepositoryProvider = Provider<ContentRepository>((_) => MockContentRepository());
final notificationRepositoryProvider = Provider<NotificationRepository>((_) => MockNotificationRepository());
final supportRepositoryProvider = Provider<SupportRepository>((_) => MockSupportRepository());

// Device services
final quickLoginServiceProvider = Provider((_) => QuickLoginService());
final socialAuthServiceProvider = Provider((_) => SocialAuthService());
