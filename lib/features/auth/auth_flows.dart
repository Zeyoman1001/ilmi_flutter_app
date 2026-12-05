import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/router/app_router.dart';
import '../../core/state/auth_controller.dart';
import '../../core/state/settings_controller.dart';
import '../../core/widgets/common.dart';
import '../../data/models/auth_models.dart';

/// Shared post-login logic for all login paths.
Future<void> completeLogin(BuildContext context, WidgetRef ref, Session session) async {
  await ref.read(authControllerProvider.notifier).signIn(session);
  if (!context.mounted) return;
  showMessage(context, 'INF003');

  // UC004 ALT002: offer Quick Login once after the first successful login.
  final settings = ref.read(settingsControllerProvider);
  final supported = await ref.read(quickLoginServiceProvider).isSupported();
  if (!context.mounted) return;
  if (supported && !settings.quickLoginOffered && !settings.quickLoginEnabled) {
    context.go(Routes.quickLoginSetup);
  } else {
    context.go(Routes.home);
  }
}

/// UC003 ALT001 / UC002 ALT003-ALT004: Google or Apple.
Future<void> continueWithProvider(BuildContext context, WidgetRef ref, ExternalProvider provider) async {
  try {
    final account = await ref.read(socialAuthServiceProvider).signIn(provider);
    final deviceId = await ref.read(sessionStorageProvider).deviceId();
    try {
      final session = await ref.read(authRepositoryProvider).loginExternal(provider, account.idToken, deviceId: deviceId);
      if (context.mounted) await completeLogin(context, ref, session);
    } on AppException catch (e) {
      // No ilmi account for this email -> complete profile (registration).
      if (e.code == 'auth.external_login_not_registered' && context.mounted) {
        context.push(Routes.register, extra: account);
      } else {
        rethrow;
      }
    }
  } on AppException catch (e) {
    if (!context.mounted) return;
    if (e.messageKey == 'ERR020') {
      showMessage(context, 'ERR020', kind: MessageKind.error, args: {'provider': provider.api});
    } else {
      showError(context, e);
    }
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}

/// UC004 main flow: OS prompt -> sign server challenge -> session.
Future<void> quickLogin(BuildContext context, WidgetRef ref) async {
  final service = ref.read(quickLoginServiceProvider);
  try {
    final ok = await service.authenticate(context.tr('quick.reason'));
    if (!ok) return; // ALT001: cancelled -> stay on login screen
    final repo = ref.read(authRepositoryProvider);
    final deviceId = await ref.read(sessionStorageProvider).deviceId();
    final challenge = await repo.quickLoginChallenge(deviceId);
    final signature = await service.keys.sign(challenge);
    final session = await repo.quickLogin(deviceId: deviceId, challenge: challenge, signature: signature);
    if (context.mounted) await completeLogin(context, ref, session);
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}
