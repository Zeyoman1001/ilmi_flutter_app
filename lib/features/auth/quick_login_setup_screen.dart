import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:local_auth/local_auth.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/providers.dart';
import '../../core/router/app_router.dart';
import '../../core/state/auth_controller.dart';
import '../../core/state/settings_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import 'authflow_widgets.dart';

final _biometricTypesProvider = FutureProvider.autoDispose<List<BiometricType>>(
    (ref) => ref.watch(quickLoginServiceProvider).availableTypes());

/// UC004 ALT002: offered once after the first successful login.
/// Registers this device's public key with the backend (BR07: one account
/// per device; enabling here replaces any previous account).
class QuickLoginSetupScreen extends ConsumerStatefulWidget {
  const QuickLoginSetupScreen({super.key});
  @override
  ConsumerState<QuickLoginSetupScreen> createState() => _QuickLoginSetupScreenState();
}

class _QuickLoginSetupScreenState extends ConsumerState<QuickLoginSetupScreen> {
  bool _loading = false;

  Future<void> _done() async {
    await ref.read(settingsControllerProvider.notifier).markQuickLoginOffered();
    if (mounted) context.go(Routes.home);
  }

  Future<void> _enable() async {
    final service = ref.read(quickLoginServiceProvider);
    final profile = ref.read(authControllerProvider).profile;
    if (profile == null) return _done();
    setState(() => _loading = true);
    try {
      if (!await service.authenticate(context.tr('quick.reason'))) return;
      final deviceId = await ref.read(sessionStorageProvider).deviceId();
      final publicKey = await service.keys.publicKey();
      await ref.read(authRepositoryProvider).registerQuickLogin(deviceId: deviceId, publicKey: publicKey);
      await ref.read(settingsControllerProvider.notifier).setQuickLogin(profile.id, profile.email);
      if (!mounted) return;
      showMessage(context, 'quick.enabled');
      await _done();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final types = ref.watch(_biometricTypesProvider);
    final onTap = _loading ? null : _enable;
    return Scaffold(
      appBar: AuthFlowHeader(title: context.tr('authx.quick.header'), showBack: false, onClose: _loading ? () {} : _done),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
          AuthQuestion(title: context.tr('authx.quick.title'), subtitle: context.tr('quick.setup.subtitle')),
          const _Illustration(),
          const SizedBox(height: 24),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.info_outline, size: 16, color: AppColors.textHint),
            const SizedBox(width: 8),
            Expanded(child: Text(context.tr('quick.note'), style: const TextStyle(fontSize: 12, color: AppColors.textHint))),
          ]),
        ]),
      ),
      bottomNavigationBar: AuthBottomBar(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Center(child: AuthTextLink(label: context.tr('authx.quick.skip'), onTap: _loading ? null : _done)),
          const SizedBox(height: 8),
          types.when(
            loading: () => const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
            error: (_, __) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(context.tr('quick.unsupported'), textAlign: TextAlign.center),
            ),
            data: (list) {
              final face = list.contains(BiometricType.face);
              final finger = list.contains(BiometricType.fingerprint) ||
                  list.contains(BiometricType.strong) ||
                  list.contains(BiometricType.weak);
              return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (face)
                  _OptionButton(
                    icon: const SvgIcon('auth_face_id', size: 24, color: AppColors.navy500),
                    label: context.tr('authx.quick.setupFace'),
                    onTap: onTap,
                  ),
                if (finger)
                  _OptionButton(
                    icon: const Icon(Icons.fingerprint, size: 24, color: AppColors.navy500),
                    label: context.tr('authx.quick.setupFingerprint'),
                    onTap: onTap,
                  ),
                // Device credential fallback is always offered by the OS prompt.
                _OptionButton(
                  icon: const SvgIcon('auth_passcode', size: 24, color: Colors.white),
                  label: context.tr('authx.quick.usePasscode'),
                  onTap: onTap,
                  dark: true,
                ),
              ]);
            },
          ),
          if (_loading) const LinearProgressIndicator(minHeight: 2, color: AppColors.navy500, backgroundColor: AppColors.navyTint),
        ]),
      ),
    );
  }
}

/// Simplified Figma "approved" illustration: face-ID mark on a tinted disc
/// with the lavender/seablue accents.
class _Illustration extends StatelessWidget {
  const _Illustration();

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 200,
        child: Stack(alignment: Alignment.center, children: [
          Container(
            width: 161,
            height: 161,
            decoration: const BoxDecoration(color: AppColors.seablue100, shape: BoxShape.circle),
          ),
          Container(
            width: 96,
            height: 96,
            decoration: const BoxDecoration(color: AppColors.navy500, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: const SvgIcon('auth_face_id', size: 48, color: Colors.white),
          ),
          PositionedDirectional(
            top: 12,
            end: 92,
            child: Transform.rotate(
              angle: 0.1,
              child: Container(
                width: 44,
                height: 50,
                decoration: BoxDecoration(color: AppColors.lime400, borderRadius: BorderRadius.circular(AppRadius.xs)),
                alignment: Alignment.center,
                child: const SvgIcon('auth_face_id', size: 22, color: AppColors.navy500),
              ),
            ),
          ),
          PositionedDirectional(
            top: 24,
            start: 70,
            child: Transform.rotate(
              angle: -0.5,
              child: Container(
                width: 10,
                height: 40,
                decoration: BoxDecoration(color: AppColors.lavender400, borderRadius: BorderRadius.circular(4)),
              ),
            ),
          ),
        ]),
      );
}

/// Figma quick-login CTA: tinted ("SET UP FACE ID") or dark ("CREATE A PASSCODE").
class _OptionButton extends StatelessWidget {
  const _OptionButton({required this.icon, required this.label, required this.onTap, this.dark = false});
  final Widget icon;
  final String label;
  final VoidCallback? onTap;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final fg = dark ? Colors.white : AppColors.navy500;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: FilledButton(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          backgroundColor: dark ? AppColors.navy700 : AppColors.navy500.withValues(alpha: 0.1),
          foregroundColor: fg,
          minimumSize: const Size.fromHeight(56),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          icon,
          const SizedBox(width: 8),
          Flexible(
            child: Text(label.toUpperCase(),
                overflow: TextOverflow.ellipsis, style: AppFonts.heading(14, color: fg, height: 20 / 14)),
          ),
        ]),
      ),
    );
  }
}
