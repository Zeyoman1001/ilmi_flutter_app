import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/providers.dart';
import '../../core/router/app_router.dart';
import '../../core/state/auth_controller.dart';
import '../../core/state/settings_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../data/models/user_models.dart';
import '../account/account_widgets.dart';
import 'accessibility_settings_screen.dart';

/// Signed-in users' server-side settings (GET/PUT /api/me/settings).
final userSettingsProvider = FutureProvider.autoDispose<UserSettings?>((ref) async {
  final auth = ref.watch(authControllerProvider);
  if (auth.isGuest) return null;
  return ref.read(profileRepositoryProvider).getSettings();
});

/// UC001 Change application settings (Figma "Settings") - language,
/// email notifications, change password and accessibility (sub-screen).
/// Available to guests too ("Available before you sign in").
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _setLanguage(BuildContext context, WidgetRef ref, String code) async {
    await ref.read(settingsControllerProvider.notifier).setLanguage(code);
    final current = ref.read(userSettingsProvider).valueOrNull;
    if (current != null) {
      try {
        await ref.read(profileRepositoryProvider).updateSettings(current.copyWith(language: code));
      } catch (_) {/* local change still applies */}
    }
    if (context.mounted) showMessage(context, 'INF008');
  }

  Future<void> _setUserSettings(BuildContext context, WidgetRef ref, UserSettings s) async {
    try {
      await ref.read(profileRepositoryProvider).updateSettings(s);
      ref.invalidate(userSettingsProvider);
      if (context.mounted) showMessage(context, 'INF008');
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  Future<void> _pickLanguage(BuildContext context, WidgetRef ref) async {
    final current = ref.read(settingsControllerProvider).languageCode;
    final code = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => _SheetBody(
        title: ctx.tr('acct.set.chooseLanguage'),
        children: [
          for (final (c, key) in const [('ar', 'settings.arabic'), ('en', 'settings.english')])
            _RadioCard(label: ctx.tr(key), selected: current == c, onTap: () => Navigator.pop(ctx, c)),
        ],
      ),
    );
    if (code != null && code != current && context.mounted) await _setLanguage(context, ref, code);
  }

  void _openNotifications(BuildContext context, WidgetRef ref) => showModalBottomSheet<void>(
        context: context,
        backgroundColor: AppColors.surface,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        builder: (ctx) => Consumer(
          builder: (ctx, ref, _) {
            final s = ref.watch(userSettingsProvider).valueOrNull;
            return _SheetBody(
              title: ctx.tr('settings.emailNotifications'),
              children: s == null
                  ? [const Center(child: CircularProgressIndicator())]
                  : [
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(ctx.tr('settings.emailNotifications'), style: const TextStyle(fontSize: 16, color: AppColors.navy700)),
                        subtitle: Text(ctx.tr('settings.emailNotifications.desc')),
                        value: s.marketingEmailsOptIn,
                        onChanged: (v) => _setUserSettings(ctx, ref, s.copyWith(marketingEmailsOptIn: v)),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(ctx.tr('settings.newsletter'), style: const TextStyle(fontSize: 16, color: AppColors.navy700)),
                        value: s.newsletterOptIn,
                        onChanged: (v) => _setUserSettings(ctx, ref, s.copyWith(newsletterOptIn: v)),
                      ),
                    ],
            );
          },
        ),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsControllerProvider);
    final userSettings = ref.watch(userSettingsProvider).valueOrNull;
    final auth = ref.watch(authControllerProvider);
    final isGuest = auth.isGuest;
    final canChangePassword = !isGuest && auth.profile != null && !auth.profile!.isExternalAccount;

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AcctTopBar(title: context.tr('settings.title').toUpperCase()),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
        if (isGuest)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(context.tr('settings.subtitle'),
                textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          ),
        AcctOutlinedRow(
          label: context.tr('settings.language'),
          subtitle: context.tr(settings.languageCode == 'ar' ? 'settings.arabic' : 'settings.english'),
          onTap: () => _pickLanguage(context, ref),
        ),
        if (userSettings != null)
          AcctOutlinedRow(
            label: context.tr('account.notifications'),
            onTap: () => _openNotifications(context, ref),
          ),
        if (canChangePassword)
          AcctOutlinedRow(
            label: context.tr('changePassword.title'),
            onTap: () => context.push(Routes.changePassword),
          ),
        AcctOutlinedRow(
          label: context.tr('acct.set.accessibility'),
          subtitle: settings.accessibility == AccessibilityMode.none
              ? context.tr('acct.a11y.off')
              : context.tr(settings.accessibility.key),
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AccessibilitySettingsScreen())),
        ),
      ]),
    );
  }
}

class _SheetBody extends StatelessWidget {
  const _SheetBody({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: AppColors.navy100, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 16),
            Text(title, style: AppFonts.heading(18, color: AppColors.navy500)),
            const SizedBox(height: 16),
            ...children,
          ]),
        ),
      );
}

class _RadioCard extends StatelessWidget {
  const _RadioCard({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Material(
          color: selected ? AppColors.seablue100 : AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.s),
            side: BorderSide(color: selected ? AppColors.seablue400 : AppColors.navy100),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.s),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Row(children: [
                Expanded(child: Text(label, style: const TextStyle(fontSize: 16, color: AppColors.navy700))),
                Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off,
                    color: selected ? AppColors.navy500 : AppColors.iconSecondary),
              ]),
            ),
          ),
        ),
      );
}
