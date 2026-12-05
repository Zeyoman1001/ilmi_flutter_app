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
    return Scaffold(
      appBar: AppBar(automaticallyImplyLeading: false),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(24), children: [
          Container(
            width: 72,
            height: 72,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(20)),
            child: const Icon(Icons.fingerprint, size: 40, color: AppColors.primary),
          ),
          const SizedBox(height: 20),
          Text(context.tr('quick.setup.title'), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(context.tr('quick.setup.subtitle'), style: const TextStyle(color: AppColors.textSecondary)),
          const SizedBox(height: 24),
          types.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => Text(context.tr('quick.unsupported')),
            data: (list) {
              final face = list.contains(BiometricType.face);
              final finger = list.contains(BiometricType.fingerprint) ||
                  list.contains(BiometricType.strong) ||
                  list.contains(BiometricType.weak);
              return Column(children: [
                if (face) _Option(Icons.face_retouching_natural, 'quick.faceId', onTap: _loading ? null : _enable),
                if (finger) _Option(Icons.fingerprint, 'quick.fingerprint', onTap: _loading ? null : _enable),
                // Device credential fallback is always offered by the OS prompt.
                _Option(Icons.pin_outlined, 'quick.passcode', onTap: _loading ? null : _enable),
              ]);
            },
          ),
          const SizedBox(height: 8),
          Row(children: [
            const Icon(Icons.info_outline, size: 16, color: AppColors.textHint),
            const SizedBox(width: 8),
            Expanded(child: Text(context.tr('quick.note'), style: const TextStyle(fontSize: 12, color: AppColors.textHint))),
          ]),
          if (_loading) const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
        ]),
      ),
      bottomNavigationBar: BottomAction(
        child: TextButton(onPressed: _loading ? null : _done, child: Text(context.tr('quick.skip'))),
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option(this.icon, this.labelKey, {required this.onTap});
  final IconData icon;
  final String labelKey;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          leading: CircleAvatar(
            backgroundColor: AppColors.primaryLight,
            child: Icon(icon, color: AppColors.primary),
          ),
          title: Text(context.tr(labelKey), style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(context.tr('$labelKey.desc')),
          trailing: const Icon(Icons.chevron_right),
          onTap: onTap,
        ),
      );
}
