import 'package:flutter/services.dart';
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
///
/// Figma: "Onboarding step 1/2" and "Onboarding step 3 - Guest access"
/// (Registration | Login | Onboarding page, section "Onboarding").
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});
  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _page = PageController();
  int _index = 0;

  static const _amber = Color(0xFFFFB500); // accessibility shortcut
  static const _dotInactive = Color(0xFF536F85);

  static const _pages = [
    ('$figmaAsset/entry_onboarding_1.png', 'entry.onboarding.1.title', 'entry.onboarding.1.body'),
    ('$figmaAsset/entry_onboarding_2.png', 'entry.onboarding.2.title', 'entry.onboarding.2.body'),
    ('$figmaAsset/entry_onboarding_3.png', 'entry.onboarding.3.title', 'entry.onboarding.3.body'),
  ];

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  /// Marks onboarding done, then lands on login; [then] can continue from
  /// there (guest -> home, create account -> register).
  Future<void> _finish({required bool completed, void Function(GoRouter router)? then}) async {
    // BR03: log completion for analytics. TODO: hook up the analytics SDK.
    debugPrint('onboarding ${completed ? 'completed' : 'skipped'}');
    await ref.read(settingsControllerProvider.notifier).completeOnboarding();
    if (!mounted) return;
    final router = GoRouter.of(context);
    if (then == null) {
      router.go(Routes.login);
    } else {
      then(router);
    }
  }

  // Reduced motion: jump straight to the next page.
  void _next() => MediaQuery.disableAnimationsOf(context)
      ? _page.jumpToPage(_index + 1)
      : _page.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeOut);

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsControllerProvider);
    final last = _index == _pages.length - 1;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.navy500,
        body: SafeArea(
          child: Column(children: [
            // Header: accessibility + language (start), logo (centre), skip (end).
            SizedBox(
              width: double.infinity,
              height: 88,
              child: Stack(alignment: Alignment.center, children: [
                const IlmiLogo(size: 64, onDark: true),
                PositionedDirectional(
                  start: 16,
                  child: Row(children: [
                    Semantics(
                      button: true,
                      label: context.tr('settings.accessibility'),
                      child: Tooltip(
                        message: context.tr('settings.accessibility'),
                        child: InkResponse(
                          onTap: () => context.push(Routes.settings),
                          radius: 24,
                          child: Container(
                            width: tapSize(context),
                            height: tapSize(context),
                            decoration: const BoxDecoration(color: _amber, shape: BoxShape.circle),
                            child: const Icon(Icons.accessibility_new, size: 24, color: AppColors.navy700),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Language can be chosen before anything else (UC012 description).
                    _LanguageToggle(
                      value: settings.languageCode,
                      onChanged: (code) => ref.read(settingsControllerProvider.notifier).setLanguage(code),
                    ),
                  ]),
                ),
                PositionedDirectional(
                  end: 4,
                  child: _LinkButton(label: context.tr('common.skip'), onPressed: () => _finish(completed: false)),
                ),
              ]),
            ),
            Expanded(
              child: PageView.builder(
                controller: _page,
                itemCount: _pages.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (_, i) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: ExcludeSemantics(
                    child: Image.asset(_pages[i].$1, fit: BoxFit.contain, filterQuality: FilterQuality.medium),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            _Dots(count: _pages.length, index: _index, inactive: _dotInactive),
            const SizedBox(height: 20),
            AnimatedSwitcher(
              duration: motion(context, const Duration(milliseconds: 200)),
              child: _PageText(
                key: ValueKey(_index),
                title: context.tr(_pages[_index].$2),
                body: context.tr(_pages[_index].$3),
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 20, 16, 16),
              child: last ? _lastActions(context) : _LinkButton(label: context.tr('common.next'), onPressed: _next),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _lastActions(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.white,
            side: const BorderSide(color: Colors.white),
          ),
          onPressed: () => _finish(completed: true, then: (r) => r.go(Routes.home)),
          child: Text(context.tr('entry.onboarding.guest').toUpperCase()),
        ),
        const SizedBox(height: 8),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: AppColors.navy500),
          onPressed: () => _finish(completed: true, then: (r) {
            r.go(Routes.login);
            r.push(Routes.register);
          }),
          child: Text(context.tr('entry.onboarding.createAccount').toUpperCase()),
        ),
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text(context.tr('entry.haveAccount'), style: const TextStyle(color: Colors.white, fontSize: 14)),
          _LinkButton(label: context.tr('entry.logIn'), onPressed: () => _finish(completed: true)),
        ]),
      ]);
}

class _PageText extends StatelessWidget {
  const _PageText({super.key, required this.title, required this.body});
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(title, textAlign: TextAlign.center, style: AppFonts.heading(28, color: Colors.white, height: 1.2)),
          if (body.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(body, textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, color: Colors.white, height: 1.5)),
          ],
        ]),
      );
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.index, required this.inactive});
  final int count;
  final int index;
  final Color inactive;

  @override
  Widget build(BuildContext context) => Semantics(
        label: '${index + 1} / $count',
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var i = 0; i < count; i++)
            AnimatedContainer(
              duration: motion(context, const Duration(milliseconds: 200)),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: i == index ? 22 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: i == index ? Colors.white : inactive,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
        ]),
      );
}

/// Underlined uppercase white link ("SKIP", "LOG IN").
class _LinkButton extends StatelessWidget {
  const _LinkButton({required this.label, required this.onPressed});
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
        style: TextButton.styleFrom(foregroundColor: Colors.white, minimumSize: const Size(48, 44)),
        onPressed: onPressed,
        child: Text(
          label.toUpperCase(),
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 13,
            decoration: TextDecoration.underline,
            decorationColor: Colors.white,
          ),
        ),
      );
}

/// Compact EN / ع switch styled for the navy header.
class _LanguageToggle extends StatelessWidget {
  const _LanguageToggle({required this.value, required this.onChanged});
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Semantics(
        label: context.tr('entry.language'),
        child: Container(
          height: 32,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.white54),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            for (final (code, label) in const [('en', 'EN'), ('ar', 'ع')])
              Semantics(
                selected: value == code,
                button: true,
                child: GestureDetector(
                  onTap: () => onChanged(code),
                  child: AnimatedContainer(
                    duration: motion(context, const Duration(milliseconds: 150)),
                    width: 30,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: value == code ? Colors.white : Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(label,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: value == code ? AppColors.navy500 : Colors.white,
                        )),
                  ),
                ),
              ),
          ]),
        ),
      );
}
