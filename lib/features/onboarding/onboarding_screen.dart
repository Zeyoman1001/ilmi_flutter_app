import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/router/app_router.dart';
import '../../core/state/settings_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';

/// UC012 Onboarding. Steps can be skipped (ALT001). Content will come from the
/// CMS and the final journey from UX (BR01/BR02); placeholders for now.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});
  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _page = PageController();
  int _index = 0;

  static const _pages = [
    (Icons.science_outlined, 'onboarding.1.title', 'onboarding.1.body'),
    (Icons.explore_outlined, 'onboarding.2.title', 'onboarding.2.body'),
    (Icons.family_restroom_outlined, 'onboarding.3.title', 'onboarding.3.body'),
  ];

  Future<void> _finish({required bool completed}) async {
    // BR03: log completion for analytics. TODO: hook up the analytics SDK.
    debugPrint('onboarding ${completed ? 'completed' : 'skipped'}');
    await ref.read(settingsControllerProvider.notifier).completeOnboarding();
    if (mounted) context.go(Routes.login);
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsControllerProvider);
    final last = _index == _pages.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
            child: Row(children: [
              // Language can be chosen before anything else (UC012 description).
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'en', label: Text('EN')),
                  ButtonSegment(value: 'ar', label: Text('ع')),
                ],
                selected: {settings.languageCode},
                showSelectedIcon: false,
                onSelectionChanged: (s) => ref.read(settingsControllerProvider.notifier).setLanguage(s.first),
              ),
              const Spacer(),
              TextButton(onPressed: () => _finish(completed: false), child: Text(context.tr('common.skip'))),
            ]),
          ),
          Expanded(
            child: PageView.builder(
              controller: _page,
              itemCount: _pages.length,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder: (_, i) {
                final (icon, title, body) = _pages[i];
                return Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    if (i == 0) const IlmiLogo(size: 88) else
                      Container(
                        padding: const EdgeInsets.all(28),
                        decoration: const BoxDecoration(color: AppColors.primaryLight, shape: BoxShape.circle),
                        child: Icon(icon, size: 64, color: AppColors.primary),
                      ),
                    const SizedBox(height: 40),
                    Text(context.tr(title), textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 12),
                    Text(context.tr(body), textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 15, color: AppColors.textSecondary, height: 1.5)),
                  ]),
                );
              },
            ),
          ),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 0; i < _pages.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: i == _index ? 22 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: i == _index ? AppColors.primary : AppColors.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
          ]),
          Padding(
            padding: const EdgeInsets.all(20),
            child: FilledButton(
              onPressed: last
                  ? () => _finish(completed: true)
                  : () => _page.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeOut),
              child: Text(context.tr(last ? 'onboarding.getStarted' : 'common.next')),
            ),
          ),
        ]),
      ),
    );
  }
}
