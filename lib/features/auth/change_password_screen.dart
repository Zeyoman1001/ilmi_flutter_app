import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/providers.dart';
import '../../core/state/settings_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/form_fields.dart';
import '../account/account_widgets.dart';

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
  void initState() {
    super.initState();
    _new.addListener(_onNewChanged);
  }

  void _onNewChanged() => setState(() {});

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
  Widget build(BuildContext context) {
    final pw = _new.text;
    // GSR014 rules (same as Validators.password), shown as a live checklist.
    final rules = [
      ('acct.cp.ruleLength', pw.length >= AppConfig.minPasswordLength),
      ('acct.cp.ruleUpper', pw.contains(RegExp(r'[A-Z]'))),
      ('acct.cp.ruleLower', pw.contains(RegExp(r'[a-z]'))),
      ('acct.cp.ruleDigit', pw.contains(RegExp(r'\d'))),
      ('acct.cp.ruleSpecial', pw.contains(RegExp(r'[^A-Za-z0-9]'))),
    ];
    final met = rules.where((r) => r.$2).length;

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AcctTopBar(title: context.tr('changePassword.title')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Form(
            key: _form,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(context.tr('acct.cp.heading'), style: AppFonts.heading(22, color: AppColors.navy500)),
              const SizedBox(height: 8),
              Text(context.tr('acct.cp.body'), style: const TextStyle(fontSize: 16, color: AppColors.textSecondary, height: 1.5)),
              const SizedBox(height: 24),
              PasswordField(label: context.tr('changePassword.current'), controller: _current, validator: Validators.required),
              PasswordField(
                label: context.tr('forgot.newPassword'),
                controller: _new,
                validator: Validators.password,
              ),
              if (pw.isNotEmpty) ...[
                _StrengthRow(met: met, total: rules.length),
                const SizedBox(height: 16),
              ],
              PasswordField(
                label: context.tr('forgot.confirmPassword'),
                controller: _confirm,
                validator: (v) => v != _new.text ? 'validation.passwordMismatch' : null,
              ),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: acctFill, borderRadius: BorderRadius.circular(AppRadius.s)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(context.tr('acct.cp.mustInclude'), style: AppFonts.heading(14, color: AppColors.navy700)),
                  const SizedBox(height: 12),
                  for (final (key, ok) in rules)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(children: [
                        Icon(ok ? Icons.check_circle : Icons.radio_button_unchecked,
                            size: 16, color: ok ? AppColors.success : AppColors.iconSecondary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            context.tr(key, {'n': '${AppConfig.minPasswordLength}'}),
                            style: TextStyle(fontSize: 13, color: ok ? AppColors.navy700 : AppColors.textSecondary),
                          ),
                        ),
                      ]),
                    ),
                ]),
              ),
            ]),
          ),
        ),
      ),
      bottomNavigationBar: BottomAction(
        child: LoadingButton(label: context.tr('common.save').toUpperCase(), loading: _loading, onPressed: _submit),
      ),
    );
  }
}

/// "Password strength ......... Strong ▮▮▮" indicator (visual only).
class _StrengthRow extends StatelessWidget {
  const _StrengthRow({required this.met, required this.total});
  final int met;
  final int total;

  @override
  Widget build(BuildContext context) {
    final level = met >= total ? 3 : (met >= 3 ? 2 : 1);
    final (label, color) = switch (level) {
      3 => ('acct.cp.strong', AppColors.success),
      2 => ('acct.cp.medium', AppColors.warning),
      _ => ('acct.cp.weak', AppColors.danger),
    };
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(children: [
        Expanded(child: Text(context.tr('acct.cp.strength'), style: const TextStyle(fontSize: 14, color: AppColors.textSecondary))),
        Text(context.tr(label), style: AppFonts.heading(14, color: color)),
        const SizedBox(width: 8),
        for (var i = 0; i < 3; i++)
          Container(
            width: 20,
            height: 6,
            margin: const EdgeInsetsDirectional.only(start: 2),
            decoration: BoxDecoration(
              color: i < level ? color : AppColors.navyTint,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
      ]),
    );
  }
}
