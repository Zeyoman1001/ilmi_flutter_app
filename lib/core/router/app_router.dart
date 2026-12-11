import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/account/account_screen.dart';
import '../../features/account/profile_screen.dart';
import '../../features/auth/change_password_screen.dart';
import '../../features/auth/forgot_password_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/otp_screen.dart';
import '../../features/auth/quick_login_setup_screen.dart';
import '../../features/auth/register_screen.dart';
import '../../features/contact/contact_screen.dart';
import '../../data/models/content_models.dart';
import '../../features/events/event_detail_screen.dart';
import '../../features/events/whats_on_screen.dart';
import '../../features/explore/exhibition_detail_screen.dart';
import '../../features/explore/explore_screen.dart';
import '../../features/explore/galleries_screen.dart';
import '../../features/family/add_dependent_screen.dart';
import '../../features/family/dependent_profile_screen.dart';
import '../../features/family/family_screen.dart';
import '../../features/family/link_profile_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/notifications/notifications_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/shell/coming_soon_screen.dart';
import '../../features/shell/main_shell.dart';
import '../../features/splash/splash_screen.dart';
import '../../features/updates/update_detail_screen.dart';
import '../../features/updates/updates_screen.dart';
import '../services/social_auth_service.dart';
import '../state/auth_controller.dart';
import '../state/settings_controller.dart';

class Routes {
  Routes._();
  static const splash = '/splash';
  static const onboarding = '/onboarding';
  static const login = '/login';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';
  static const otp = '/otp';
  static const quickLoginSetup = '/quick-login-setup';
  static const settings = '/settings';
  static const contact = '/contact';

  // Bottom tabs (Figma: Home, Portfolio, Explore, Map, Tickets)
  static const home = '/home';
  static const portfolio = '/portfolio';
  static const explore = '/explore';
  static const map = '/map';
  static const tickets = '/tickets';

  // Pushed from the home header / account menu
  static const updates = '/updates';
  static const family = '/family';
  static const account = '/account';
  static const whatsOn = '/whats-on';
  static const galleries = '/galleries';
  static const event = '/event'; // extra: EventItem

  // Full-screen details
  static String update(String id) => '/update/$id';
  static String exhibition(String id) => '/exhibition/$id';
  static const addDependent = '/dependent/add';
  static const linkDependent = '/dependent/link';
  static String dependent(String id) => '/dependent/view/$id';
  static const profile = '/profile';
  static const notifications = '/notifications';
  static const changePassword = '/change-password';

  /// Routes that need a signed-in user.
  static const _protected = [family, '/dependent', profile, notifications, changePassword, quickLoginSetup];
  static bool isProtected(String loc) => _protected.any(loc.startsWith);

  static const _publicEntry = [splash, onboarding, login, register, forgotPassword, otp];
  static bool isEntry(String loc) => _publicEntry.any(loc.startsWith);
}

/// Bridges Riverpod state changes to GoRouter.refreshListenable.
class _RouterRefresh extends ChangeNotifier {
  _RouterRefresh(Ref ref) {
    ref.listen(authControllerProvider, (_, __) => notifyListeners());
    ref.listen(settingsControllerProvider.select((s) => s.onboardingDone), (_, __) => notifyListeners());
  }
}

final _rootKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _RouterRefresh(ref);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    navigatorKey: _rootKey,
    initialLocation: Routes.splash,
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final settings = ref.read(settingsControllerProvider);
      final loc = state.matchedLocation;

      if (auth.status == AuthStatus.unknown) return loc == Routes.splash ? null : Routes.splash;

      if (loc == Routes.splash) {
        if (!settings.onboardingDone) return Routes.onboarding; // UC012
        return auth.status == AuthStatus.authenticated ? Routes.home : Routes.login;
      }
      if (auth.status == AuthStatus.guest && Routes.isProtected(loc)) return Routes.login;
      if (auth.status == AuthStatus.authenticated && (loc == Routes.login || loc == Routes.onboarding)) {
        return Routes.home;
      }
      // Family management is for adults/parents only (UC017 BR01).
      if (loc.startsWith(Routes.family) || loc.startsWith('/dependent')) {
        if (!(auth.profile?.canManageFamily ?? false)) return Routes.home;
      }
      return null;
    },
    routes: [
      GoRoute(path: Routes.splash, builder: (_, __) => const SplashScreen()),
      GoRoute(path: Routes.onboarding, builder: (_, __) => const OnboardingScreen()),
      GoRoute(path: Routes.login, builder: (_, __) => const LoginScreen()),
      GoRoute(
        path: Routes.register,
        builder: (_, s) => RegisterScreen(social: s.extra as SocialAccount?),
      ),
      GoRoute(path: Routes.forgotPassword, builder: (_, __) => const ForgotPasswordScreen()),
      GoRoute(path: Routes.otp, builder: (_, s) => OtpScreen(args: s.extra! as OtpArgs)),
      GoRoute(path: Routes.quickLoginSetup, builder: (_, __) => const QuickLoginSetupScreen()),
      GoRoute(path: Routes.settings, builder: (_, __) => const SettingsScreen()),
      GoRoute(path: Routes.contact, builder: (_, __) => const ContactScreen()),
      GoRoute(path: '/update/:id', builder: (_, s) => UpdateDetailScreen(id: s.pathParameters['id']!)),
      GoRoute(path: '/exhibition/:id', builder: (_, s) => ExhibitionDetailScreen(id: s.pathParameters['id']!)),
      GoRoute(path: Routes.addDependent, builder: (_, __) => const AddDependentScreen()),
      GoRoute(path: Routes.linkDependent, builder: (_, __) => const LinkProfileScreen()),
      GoRoute(path: '/dependent/view/:id', builder: (_, s) => DependentProfileScreen(id: s.pathParameters['id']!)),
      GoRoute(path: Routes.profile, builder: (_, __) => const ProfileScreen()),
      GoRoute(path: Routes.notifications, builder: (_, __) => const NotificationsScreen()),
      GoRoute(path: Routes.changePassword, builder: (_, __) => const ChangePasswordScreen()),
      GoRoute(path: Routes.updates, builder: (_, __) => const UpdatesScreen()),
      GoRoute(path: Routes.family, builder: (_, __) => const FamilyScreen()),
      GoRoute(path: Routes.account, builder: (_, __) => const AccountScreen()),
      GoRoute(path: Routes.whatsOn, builder: (_, __) => const WhatsOnScreen()),
      GoRoute(path: Routes.galleries, builder: (_, __) => const GalleriesScreen()),
      GoRoute(path: Routes.event, builder: (_, s) => EventDetailScreen(event: s.extra! as EventItem)),
      StatefulShellRoute.indexedStack(
        builder: (_, __, shell) => MainShell(shell: shell),
        branches: [
          StatefulShellBranch(routes: [GoRoute(path: Routes.home, builder: (_, __) => const HomeScreen())]),
          StatefulShellBranch(routes: [
            GoRoute(path: Routes.portfolio, builder: (_, __) => const ComingSoonScreen(titleKey: 'nav.portfolio')),
          ]),
          StatefulShellBranch(routes: [GoRoute(path: Routes.explore, builder: (_, __) => const ExploreScreen())]),
          StatefulShellBranch(routes: [
            GoRoute(path: Routes.map, builder: (_, __) => const ComingSoonScreen(titleKey: 'nav.map')),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: Routes.tickets, builder: (_, __) => const ComingSoonScreen(titleKey: 'nav.tickets')),
          ]),
        ],
      ),
    ],
  );
});
