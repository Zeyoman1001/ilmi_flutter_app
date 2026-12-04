# ilmi mobile app (Flutter, Android)

Skeleton of the ilmi mobile app described in *ilmi Web & Mobile SRS v3.1*
(UC001–UC020). It talks to the ilmi .NET backend but does not depend on it:
it runs fully on in-memory mock data by default.

## First-time setup

This repo has only `lib/`, `assets/`, `pubspec.yaml` and a few Android files.
Generate the rest of the platform project once:

```bash
flutter create . --platforms=android --org sa.ilmi --project-name ilmi_app
flutter pub get
flutter run
```

`flutter create` keeps files that already exist, so these hand-written files stay:

- `android/app/src/main/AndroidManifest.xml`: INTERNET, CAMERA and USE_BIOMETRIC permissions.
- `android/app/src/debug/AndroidManifest.xml`: cleartext HTTP for the local backend, debug builds only.
- `android/app/src/main/kotlin/sa/ilmi/ilmi_app/MainActivity.kt`: extends
  `FlutterFragmentActivity`, which `local_auth` needs.

After generating, set `minSdk = 23` in `android/app/build.gradle(.kts)`
(`defaultConfig { minSdk = 23 }`) for `local_auth` / `mobile_scanner`.
If `flutter create` generated a second `MainActivity.kt` under another
package path, delete it.

## Mock vs real backend

| dart-define    | Default                 | Meaning                                   |
|----------------|-------------------------|-------------------------------------------|
| `USE_MOCK`     | `true`                  | Use in-memory repositories                |
| `API_BASE_URL` | `http://10.0.2.2:5080`  | Backend root (`/api` is appended)         |

```bash
# Against a locally running backend from the Android emulator
flutter run --dart-define=USE_MOCK=false --dart-define=API_BASE_URL=http://10.0.2.2:5080
```

Every data source sits behind an interface in
`lib/data/repositories/repositories.dart`. `lib/core/providers.dart` chooses
the implementation for each one:

| Repository           | API implementation           | Notes |
|----------------------|------------------------------|-------|
| Auth                 | `ApiAuthRepository`          | All `/api/auth/*` endpoints, including Quick Login |
| Profile / Lookups    | `ApiProfileRepository`, `ApiLookupRepository` | `/api/me`, `/api/me/settings`, `/api/me/accessibility-needs`, `/api/lookups/disability-types` |
| Family               | mock only                    | Backend Family module has no controller yet |
| Content (Home/Updates/Explore) | mock only          | Backend Cms module has no controller yet |
| Notifications        | mock only                    | No controller yet |
| Support (Contact us) | mock only                    | No controller yet |

When a backend endpoint is added, implement the interface in `lib/data/api/`
and switch the provider.

## Demo data (mock mode)

- Login: `demo@ilmi.sa` / `Ilmi@Demo2026!`. The OTP for every flow is `1234`.
- "Continue with Google" signs in as the demo user. "Continue with Apple" simulates a new user and opens *Complete your profile*.
- Link dependent: code `TEEN000001` links. `ADULT00001` returns ERR013.
- The demo user already has two dependents, Yousef and Layan.

## Structure

```
lib/
  core/      config, theme, l10n (en/ar + RTL), network (dio + error mapping),
             storage, services (quick login, social), state (auth, settings),
             router (go_router + guards), shared widgets
  data/      models, repository interfaces, api/ and mock/ implementations
  features/  one folder per SRS area (auth, home, updates, explore, account,
             family, notifications, contact, settings, onboarding, shell)
```

## Known TODOs

- **Quick Login:** real ES256 device key in the Android Keystore
  (`UnimplementedDeviceKeyService` in `core/services/quick_login_service.dart`).
- **Social sign-in:** add `google_sign_in` and `sign_in_with_apple`
  (`core/services/social_auth_service.dart`).
- **Endpoints for the mock-only modules:** Family, CMS, Notifications and Support, plus self-unlink.
- **Profile:** email change and mobile change (UC007).
- **Exhibitions:** PDF export and video playback.
- **Updates:** native share sheet (`share_plus`) and external links (`url_launcher`).
- **Remember me:** clear the session on app close when it is unchecked.
- **Avatars:** replace the placeholder icons in `assets/avatars/`.
