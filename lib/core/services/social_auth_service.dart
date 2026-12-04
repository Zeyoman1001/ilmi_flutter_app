import '../../data/models/auth_models.dart';
import '../../data/mock/mock_backend.dart';
import '../config/app_config.dart';
import '../network/api_exception.dart';

/// Result of a Google / Apple sign-in. [idToken] is sent to the backend,
/// which verifies it and takes the verified email from it (BR06).
class SocialAccount {
  const SocialAccount({required this.provider, required this.idToken, required this.email, this.firstName, this.lastName});
  final ExternalProvider provider;
  final String idToken;
  final String email;
  final String? firstName;
  final String? lastName;
}

/// UC002 ALT003/ALT004, UC003 ALT001.
///
/// TODO(social): add `google_sign_in` (needs the OAuth client id /
/// google-services.json) and `sign_in_with_apple` (needs the Apple service id
/// + redirect for Android), then return the real idToken here.
class SocialAuthService {
  Future<SocialAccount> signIn(ExternalProvider provider) async {
    if (AppConfig.useMock) {
      await Future.delayed(const Duration(milliseconds: 600));
      // The demo account exists, so "Continue with Google" logs straight in;
      // Apple simulates a new user and goes to "complete profile".
      return provider == ExternalProvider.google
          ? const SocialAccount(provider: ExternalProvider.google, idToken: MockBackend.demoEmail,
              email: MockBackend.demoEmail, firstName: 'Salim', lastName: 'Al Harthy')
          : SocialAccount(provider: ExternalProvider.apple, idToken: 'relay-${DateTime.now().millisecondsSinceEpoch}@privaterelay.appleid.com',
              email: 'relay-${DateTime.now().millisecondsSinceEpoch}@privaterelay.appleid.com');
    }
    throw AppException('ERR020', args: {'provider': provider.api});
  }
}
