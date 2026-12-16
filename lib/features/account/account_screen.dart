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
import '../../data/models/user_models.dart';
import '../notifications/notifications_screen.dart';
import 'account_widgets.dart';

/// UC007 entry point: account menu (Figma "My account"). Guests see a
/// sign-in prompt plus the public items (updates, settings, contact us).
class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key});
  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  bool _savingAvatar = false;

  Future<void> _pickAvatar(UserProfile p) async {
    final id = await showAvatarPicker(context, p.avatarId);
    if (id == null || id == p.avatarId || !mounted) return;
    setState(() => _savingAvatar = true);
    try {
      final updated = await ref.read(profileRepositoryProvider).updateMe(UpdateProfileRequest(
            firstName: p.firstName,
            lastName: p.lastName,
            gender: p.gender,
            avatarId: id,
          ));
      ref.read(authControllerProvider.notifier).setProfile(updated);
      if (mounted) showMessage(context, 'profile.saved');
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _savingAvatar = false);
    }
  }

  Future<void> _disableQuickLogin() async {
    try {
      final deviceId = await ref.read(sessionStorageProvider).deviceId();
      await ref.read(authRepositoryProvider).disableQuickLogin(deviceId);
      await ref.read(quickLoginServiceProvider).keys.deleteKey();
      await ref.read(settingsControllerProvider.notifier).clearQuickLogin();
      if (mounted) showMessage(context, 'quick.disabled', kind: MessageKind.info);
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final profile = auth.profile;
    final settings = ref.watch(settingsControllerProvider);
    final unread = auth.isGuest ? 0 : ref.watch(unreadCountProvider);
    final signedIn = !auth.isGuest && profile != null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AcctTopBar(
        title: context.tr('account.appBar'),
        background: AppColors.background,
        trailing: signedIn && profile.qrCode != null
            ? AcctRoundButton(
                tooltip: context.tr('profile.qr'),
                onTap: () => showAcctQrSheet(context, profile.qrCode!),
                child: const SvgIcon('ic_qr', color: AppColors.navy500),
              )
            : null,
      ),
      body: ListView(children: [
        // Header: big round avatar with the edit badge, name and email.
        if (signedIn)
          _ProfileHeader(profile: profile, onEdit: _savingAvatar ? null : () => _pickAvatar(profile))
        else
          const _GuestHeader(),
        // White sheet with the menu.
        Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (signedIn) ...[
              _MenuItem(
                icon: Icons.notifications,
                label: context.tr('account.notifications'),
                badge: unread,
                onTap: () => context.push(Routes.notifications).then((_) => ref.invalidate(notificationsProvider)),
              ),
              _MenuItem(icon: Icons.person, label: context.tr('account.profile'), onTap: () => context.push(Routes.profile)),
              if (profile.canManageFamily)
                _MenuItem(icon: Icons.family_restroom, label: context.tr('account.family'), onTap: () => context.push(Routes.family)),
            ],
            _MenuItem(icon: Icons.campaign, label: context.tr('account.updates'), onTap: () => context.push(Routes.updates)),
            _MenuItem(icon: Icons.settings, label: context.tr('account.settings'), onTap: () => context.push(Routes.settings)),
            _MenuItem(icon: Icons.support_agent, label: context.tr('account.support'), onTap: () => context.push(Routes.contact)),
            if (signedIn)
              _MenuRow(
                icon: Icons.fingerprint,
                label: context.tr('quick.toggle'),
                onTap: null,
                trailing: Switch(
                  value: settings.quickLoginEnabled && settings.quickLoginUserId == profile.id,
                  onChanged: (on) => on ? context.push(Routes.quickLoginSetup) : _disableQuickLogin(),
                ),
              ),
            const SizedBox(height: 24),
            Center(
              child: Text(
                context.tr('account.version', {'v': AppConfig.appVersion}),
                style: AppFonts.heading(12, color: AppColors.navy500).copyWith(
                  letterSpacing: 0.5,
                  decoration: TextDecoration.underline,
                  decorationColor: AppColors.navy500,
                ),
              ),
            ),
            const SizedBox(height: 20),
            if (signedIn)
              AcctOutlineButton(
                label: context.tr('account.logout'),
                icon: Icons.logout,
                onPressed: () async {
                  if (await confirm(context, 'CON001', destructive: true, icon: Icons.logout)) {
                    await ref.read(authControllerProvider.notifier).logout();
                  }
                },
              ),
          ]),
        ),
      ]),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.profile, required this.onEdit});
  final UserProfile profile;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(children: [
          SizedBox(
            width: 150,
            height: 150,
            child: Stack(clipBehavior: Clip.none, children: [
              Container(
                decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.navy400),
                child: ClipOval(child: AvatarView(avatarId: profile.avatarId, size: 150)),
              ),
              PositionedDirectional(
                end: 0,
                bottom: 8,
                child: Tooltip(
                  message: context.tr('profile.chooseAvatar'),
                  child: Material(
                    color: AppColors.seablue300,
                    shape: const CircleBorder(side: BorderSide(color: AppColors.surface, width: 2)),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: onEdit,
                      child: SizedBox(
                        width: tapSize(context),
                        height: tapSize(context),
                        child: onEdit == null
                            ? const Padding(
                                padding: EdgeInsets.all(11),
                                child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.navy500),
                              )
                            : const Icon(Icons.manage_accounts_outlined, size: 22, color: AppColors.navy500),
                      ),
                    ),
                  ),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 16),
          Text(profile.fullName, textAlign: TextAlign.center, style: AppFonts.heading(18, color: AppColors.navy700)),
          const SizedBox(height: 4),
          Text(profile.email, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
        ]),
      );
}

class _GuestHeader extends StatelessWidget {
  const _GuestHeader();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Center(
            child: Container(
              width: 96,
              height: 96,
              decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.navyTint),
              child: const Center(child: SvgIcon('ic_profile', size: 44, color: AppColors.navy500)),
            ),
          ),
          const SizedBox(height: 16),
          Text(context.tr('account.guestTitle'), textAlign: TextAlign.center, style: AppFonts.heading(18, color: AppColors.navy700)),
          const SizedBox(height: 6),
          Text(context.tr('account.guestBody'),
              textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
          const SizedBox(height: 16),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
            onPressed: () => context.go(Routes.login),
            child: Text(context.tr('common.signIn').toUpperCase()),
          ),
          const SizedBox(height: 8),
          AcctOutlineButton(
            label: context.tr('login.register'),
            icon: Icons.person_add_alt,
            onPressed: () => context.push(Routes.register),
          ),
        ]),
      );
}

/// Menu row: purple icon, label, optional count badge and chevron.
class _MenuItem extends StatelessWidget {
  const _MenuItem({required this.icon, required this.label, required this.onTap, this.badge = 0});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) => _MenuRow(
        icon: icon,
        label: label,
        onTap: onTap,
        badge: badge,
        trailing: const AcctArrow(size: 22, color: AppColors.navy700),
      );
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({required this.icon, required this.label, required this.onTap, required this.trailing, this.badge = 0});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final Widget trailing;
  final int badge;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsetsDirectional.fromSTEB(4, 8, 0, 8),
          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.navy100))),
          child: Row(children: [
            Icon(icon, size: 26, color: AppColors.lavender400),
            const SizedBox(width: 16),
            Expanded(
              child: Row(children: [
                Flexible(child: Text(label, style: const TextStyle(fontSize: 16, color: AppColors.navy700))),
                if (badge > 0) ...[
                  const SizedBox(width: 8),
                  Container(
                    constraints: const BoxConstraints(minWidth: 18),
                    height: 18,
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: AppColors.navy500, borderRadius: BorderRadius.circular(9)),
                    child: Text('$badge', style: AppFonts.heading(11, color: Colors.white)),
                  ),
                ],
              ]),
            ),
            const SizedBox(width: 12),
            trailing,
          ]),
        ),
      );
}
