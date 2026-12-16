import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/state/settings_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../account/account_widgets.dart';

/// UC001 accessibility modes (Figma "Settings / Accessibility settings").
/// SRS: the user can only check one mode, so the options are radio cards
/// across all groups; "Reset" turns every mode off.
class AccessibilitySettingsScreen extends ConsumerWidget {
  const AccessibilitySettingsScreen({super.key});

  static const _groups = [
    ('acct.a11y.seeing', Icons.visibility_outlined,
        [AccessibilityMode.visual, AccessibilityMode.colorblind, AccessibilityMode.blindness, AccessibilityMode.tts]),
    ('acct.a11y.mobility', Icons.accessible_forward, [AccessibilityMode.motor]),
    ('acct.a11y.cognitive', Icons.psychology_outlined,
        [AccessibilityMode.cognitive, AccessibilityMode.dyslexia, AccessibilityMode.adhd, AccessibilityMode.epilepsy]),
  ];

  Future<void> _set(BuildContext context, WidgetRef ref, AccessibilityMode mode) async {
    await ref.read(settingsControllerProvider.notifier).setAccessibility(mode);
    if (!context.mounted) return;
    showMessage(context, 'INF008');
    // Colours and fonts are fixed when a screen is built, so screens that are
    // already open keep the old look until the app restarts.
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(14)),
          child: const Icon(Icons.restart_alt_rounded, color: AppColors.primary),
        ),
        title: Text(ctx.tr('a11y.restart.title'),
            textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        content: Text(ctx.tr('a11y.restart.body'),
            textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary)),
        actions: [
          SizedBox(
            width: double.infinity,
            child: FilledButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.tr('a11y.restart.ok'))),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(settingsControllerProvider).accessibility;

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AcctTopBar(
        title: context.tr('settings.accessibility'),
        trailing: current == AccessibilityMode.none
            ? null
            : TextButton(
                onPressed: () => _set(context, ref, AccessibilityMode.none),
                child: Text(context.tr('common.reset')),
              ),
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
        Text(context.tr('acct.a11y.question'), style: AppFonts.heading(22, color: AppColors.navy500)),
        const SizedBox(height: 8),
        Text(
          current == AccessibilityMode.none
              ? context.tr('settings.accessibility.none')
              : context.tr('settings.accessibility.active', {'mode': context.tr(current.key)}),
          style: const TextStyle(fontSize: 16, color: AppColors.textSecondary, height: 1.5),
        ),
        for (final (titleKey, icon, modes) in _groups)
          Container(
            margin: const EdgeInsets.only(top: 16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: acctFill, borderRadius: BorderRadius.circular(AppRadius.m)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Icon(icon, size: 24, color: AppColors.lavender400),
                const SizedBox(width: 8),
                Expanded(child: Text(context.tr(titleKey), style: AppFonts.heading(16, color: AppColors.navy700))),
              ]),
              const SizedBox(height: 8),
              Text(context.tr('acct.a11y.selectOne'), style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
              const SizedBox(height: 12),
              for (final mode in modes)
                _ModeOption(
                  mode: mode,
                  selected: current == mode,
                  // Tapping the active mode again turns it off (single-select).
                  onTap: () => _set(context, ref, current == mode ? AccessibilityMode.none : mode),
                ),
            ]),
          ),
      ]),
    );
  }
}

/// Figma "radioButton" card: title + description with a radio at the end.
class _ModeOption extends StatelessWidget {
  const _ModeOption({required this.mode, required this.selected, required this.onTap});
  final AccessibilityMode mode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Semantics(
          // Own node, so a group with one option does not merge its heading into it.
          container: true,
          inMutuallyExclusiveGroup: true,
          checked: selected,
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
                padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 12, 12),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(context.tr(mode.key), style: const TextStyle(fontSize: 16, color: AppColors.navy700)),
                      const SizedBox(height: 2),
                      Text(context.tr('${mode.key}.desc'), style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                    ]),
                  ),
                  const SizedBox(width: 8),
                  Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off,
                      color: selected ? AppColors.navy500 : AppColors.iconSecondary),
                ]),
              ),
            ),
          ),
        ),
      );
}
