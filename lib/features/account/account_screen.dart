import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/providers.dart';
import '../../core/router/app_router.dart';
import '../../core/state/auth_controller.dart';
import '../../core/state/settings_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../notifications/notifications_screen.dart';

/// UC007 entry point: account menu. Guests see a sign-in prompt plus the
/// public items (settings, contact us).
class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    final profile = auth.profile;
    final settings = ref.watch(settingsControllerProvider);
    final unread = auth.isGuest ? 0 : ref.watch(unreadCountProvider);

    return Scaffold(
      body: ListView(padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 20, 20, 24), children: [
        Text(context.tr('account.title'),
            style: const TextStyle(fontSize: 12, letterSpacing: 1.5, fontWeight: FontWeight.w700, color: AppColors.textHint)),
        const SizedBox(height: 12),
        if (auth.isGuest || profile == null)
          SectionCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Icon(Icons.person_outline, size: 40, color: AppColors.primary),
              const SizedBox(height: 8),
              Text(context.tr('account.guestTitle'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(context.tr('account.guestBody'), textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary)),
              const SizedBox(height: 16),
              FilledButton(onPressed: () => context.go(Routes.login), child: Text(context.tr('common.signIn'))),
              const SizedBox(height: 8),
              OutlinedButton(onPressed: () => context.push(Routes.register), child: Text(context.tr('login.register'))),
            ]),
          )
        else
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(12),
              leading: AvatarView(avatarId: profile.avatarId, size: 52),
              title: Text(profile.fullName, style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(profile.email),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(Routes.profile),
            ),
          ),
        const SizedBox(height: 16),
        Card(
          child: Column(children: [
            if (!auth.isGuest) ...[
              _Item(
                icon: Icons.notifications_none,
                label: context.tr('account.notifications'),
                badge: unread,
                onTap: () => context.push(Routes.notifications).then((_) => ref.invalidate(notificationsProvider)),
              ),
              _Item(icon: Icons.person_outline, label: context.tr('account.profile'), onTap: () => context.push(Routes.profile)),
              if (profile?.canManageFamily ?? false)
                _Item(icon: Icons.family_restroom, label: context.tr('account.family'), onTap: () => context.go(Routes.family)),
            ],
            _Item(icon: Icons.settings_outlined, label: context.tr('account.settings'), onTap: () => context.push(Routes.settings)),
            _Item(icon: Icons.support_agent, label: context.tr('account.support'), onTap: () => context.push(Routes.contact)),
            if (!auth.isGuest)
              SwitchListTile(
                secondary: const Icon(Icons.fingerprint, color: AppColors.primary),
                title: Text(context.tr('quick.toggle')),
                value: settings.quickLoginEnabled && settings.quickLoginUserId == profile?.id,
                onChanged: (on) => on ? context.push(Routes.quickLoginSetup) : _disableQuickLogin(context, ref),
              ),
          ]),
        ),
        const SizedBox(height: 16),
        if (!auth.isGuest)
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger, side: const BorderSide(color: AppColors.danger)),
            icon: const Icon(Icons.logout),
            label: Text(context.tr('account.logout')),
            onPressed: () async {
              if (await confirm(context, 'CON001', destructive: true, icon: Icons.logout)) {
                await ref.read(authControllerProvider.notifier).logout();
              }
            },
          ),
        const SizedBox(height: 20),
        Center(
          child: Text(context.tr('account.version', {'v': AppConfig.appVersion}),
              style: const TextStyle(fontSize: 11, letterSpacing: 1, color: AppColors.textHint)),
        ),
      ]),
    );
  }

  Future<void> _disableQuickLogin(BuildContext context, WidgetRef ref) async {
    try {
      final deviceId = await ref.read(sessionStorageProvider).deviceId();
      await ref.read(authRepositoryProvider).disableQuickLogin(deviceId);
      await ref.read(quickLoginServiceProvider).keys.deleteKey();
      await ref.read(settingsControllerProvider.notifier).clearQuickLogin();
      if (context.mounted) showMessage(context, 'quick.disabled', kind: MessageKind.info);
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }
}

class _Item extends StatelessWidget {
  const _Item({required this.icon, required this.label, required this.onTap, this.badge = 0});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) => ListTile(
        leading: Icon(icon, color: AppColors.primary),
        title: Text(label),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          if (badge > 0) Badge(label: Text('$badge')),
          const Icon(Icons.chevron_right),
        ]),
        onTap: onTap,
      );
}
