import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/providers.dart';
import '../../core/state/settings_controller.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/form_fields.dart';

/// UC008 Change password. BR03: changing the password disables Quick Login
/// on this device (the backend also revokes the device key).
class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});
  @override
  ConsumerState<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) {
      showMessage(context, 'GSR06', kind: MessageKind.error);
      return;
    }
    if (!await confirm(context, 'CON002')) return;
    setState(() => _loading = true);
    try {
      await ref.read(authRepositoryProvider).changePassword(_current.text, _new.text);
      final settings = ref.read(settingsControllerProvider);
      if (settings.quickLoginEnabled) {
        final deviceId = await ref.read(sessionStorageProvider).deviceId();
        try {
          await ref.read(authRepositoryProvider).disableQuickLogin(deviceId);
        } catch (_) {/* already revoked server-side */}
        await ref.read(quickLoginServiceProvider).keys.deleteKey();
        await ref.read(settingsControllerProvider.notifier).clearQuickLogin();
      }
      if (!mounted) return;
      showMessage(context, 'INF002');
      context.pop();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.tr('changePassword.title'))),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _form,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                PasswordField(label: context.tr('changePassword.current'), controller: _current, validator: Validators.required),
                PasswordField(
                  label: context.tr('forgot.newPassword'),
                  controller: _new,
                  helper: context.tr('password.policy'),
                  validator: Validators.password,
                ),
                PasswordField(
                  label: context.tr('forgot.confirmPassword'),
                  controller: _confirm,
                  validator: (v) => v != _new.text ? 'validation.passwordMismatch' : null,
                ),
              ]),
            ),
          ),
        ),
        bottomNavigationBar: BottomAction(
          child: LoadingButton(label: context.tr('common.save'), loading: _loading, onPressed: _submit),
        ),
      );
}
