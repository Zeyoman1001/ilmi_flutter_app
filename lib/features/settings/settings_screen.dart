import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/providers.dart';
import '../../core/state/auth_controller.dart';
import '../../core/state/settings_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../data/models/user_models.dart';

/// Signed-in users' server-side settings (GET/PUT /api/me/settings).
final userSettingsProvider = FutureProvider.autoDispose<UserSettings?>((ref) async {
  final auth = ref.watch(authControllerProvider);
  if (auth.isGuest) return null;
  return ref.read(profileRepositoryProvider).getSettings();
});

/// UC001 Change application settings - language + accessibility.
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsControllerProvider);
    final userSettings = ref.watch(userSettingsProvider).valueOrNull;
    final isGuest = ref.watch(authControllerProvider).isGuest;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(context.tr('settings.title').toUpperCase(),
              style: const TextStyle(color: AppColors.primaryDark, fontSize: 15, fontWeight: FontWeight.w800)),
          if (isGuest)
            Text(context.tr('settings.subtitle'), style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        ]),
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        SectionCard(
          title: context.tr('settings.language'),
          icon: Icons.language,
          child: Column(children: [
            for (final (code, key) in const [('ar', 'settings.arabic'), ('en', 'settings.english')])
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _RadioCard(
                  label: context.tr(key),
                  selected: settings.languageCode == code,
                  onTap: () => _setLanguage(context, ref, code),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 16),
        SectionCard(
          padding: EdgeInsets.zero,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.accessibility_new, color: AppColors.primary, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(context.tr('settings.accessibility'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                    const SizedBox(height: 4),
                    Text(
                      settings.accessibility == AccessibilityMode.none
                          ? context.tr('settings.accessibility.none')
                          : context.tr('settings.accessibility.active', {'mode': context.tr(settings.accessibility.key)}),
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ]),
                ),
                TextButton.icon(
                  onPressed: () {
                    ref.read(settingsControllerProvider.notifier).setAccessibility(AccessibilityMode.none);
                    showMessage(context, 'INF008');
                  },
                  icon: const Icon(Icons.restart_alt, size: 18),
                  label: Text(context.tr('common.reset')),
                ),
              ]),
            ),
            for (final mode in AccessibilityMode.values.skip(1)) ...[
              const Divider(),
              _ModeRow(
                mode: mode,
                on: settings.accessibility == mode,
                onChanged: (on) {
                  ref.read(settingsControllerProvider.notifier).setAccessibility(on ? mode : AccessibilityMode.none);
                  showMessage(context, 'INF008');
                },
              ),
            ],
          ]),
        ),
        if (userSettings != null) ...[
          const SizedBox(height: 16),
          SectionCard(
            title: context.tr('settings.emailNotifications'),
            icon: Icons.mail_outline,
            child: Column(children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(context.tr('settings.emailNotifications')),
                subtitle: Text(context.tr('settings.emailNotifications.desc')),
                value: userSettings.marketingEmailsOptIn,
                onChanged: (v) => _setUserSettings(context, ref, userSettings.copyWith(marketingEmailsOptIn: v)),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(context.tr('settings.newsletter')),
                value: userSettings.newsletterOptIn,
                onChanged: (v) => _setUserSettings(context, ref, userSettings.copyWith(newsletterOptIn: v)),
              ),
            ]),
          ),
        ],
      ]),
    );
  }
}

class _RadioCard extends StatelessWidget {
  const _RadioCard({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: selected ? AppColors.primaryLight : AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: selected ? AppColors.primaryBorder : AppColors.border),
          ),
          child: Row(children: [
            Expanded(child: Text(label, style: const TextStyle(fontSize: 15))),
            Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selected ? AppColors.primary : AppColors.textHint),
          ]),
        ),
      );
}

class _ModeRow extends StatelessWidget {
  const _ModeRow({required this.mode, required this.on, required this.onChanged});
  final AccessibilityMode mode;
  final bool on;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(context.tr(mode.key), style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text(context.tr('${mode.key}.desc'), style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            ]),
          ),
          _OnOff(value: true, group: on, label: context.tr('common.on'), onTap: () => onChanged(true)),
          _OnOff(value: false, group: on, label: context.tr('common.off'), onTap: () => onChanged(false)),
        ]),
      );
}

class _OnOff extends StatelessWidget {
  const _OnOff({required this.value, required this.group, required this.label, required this.onTap});
  final bool value;
  final bool group;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(value == group ? Icons.radio_button_checked : Icons.radio_button_off,
                size: 20, color: value == group ? AppColors.primary : AppColors.textHint),
            const SizedBox(width: 4),
            Text(label, style: const TextStyle(fontSize: 13)),
          ]),
        ),
      );
}
