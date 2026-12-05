import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/providers.dart';
import '../../core/router/app_router.dart';
import '../../core/state/auth_controller.dart';
import '../../core/state/settings_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/form_fields.dart';
import '../../data/models/auth_models.dart';
import 'auth_flows.dart';
import 'otp_screen.dart';

/// UC003 Login (email + password, then email OTP). Also entry to Register,
/// Forgot password, social login and Quick Login.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _remember = true;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (ref.read(authControllerProvider).sessionExpired) showMessage(context, 'err.sessionExpired', kind: MessageKind.info);
    });
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) {
      showMessage(context, 'GSR06', kind: MessageKind.error); // GSR06
      return;
    }
    setState(() => _loading = true);
    final repo = ref.read(authRepositoryProvider);
    final email = _email.text.trim();
    try {
      final otp = await repo.login(email, _password.text);
      if (!mounted) return;
      context.push(Routes.otp,
          extra: OtpArgs(
            email: email,
            initial: otp,
            onResend: () => repo.resendOtp(OtpPurpose.login, email),
            onVerify: (ctx, code) async {
              final deviceId = await ref.read(sessionStorageProvider).deviceId();
              final session = await repo.verifyLoginOtp(email, code, deviceId: deviceId);
              // TODO: "Remember me" - backend sessions are long-lived (1 year);
              // when false, clear the session on app close.
              if (ctx.mounted) await completeLogin(ctx, ref, session);
            },
          ));
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsControllerProvider);
    return Scaffold(
      appBar: AppBar(actions: [
        IconButton(
          tooltip: context.tr('settings.title'),
          icon: const Icon(Icons.settings_outlined),
          onPressed: () => context.push(Routes.settings),
        ),
      ]),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Form(
            key: _form,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Align(alignment: AlignmentDirectional.centerStart, child: IlmiLogo(size: 56)),
              const SizedBox(height: 24),
              Text(context.tr('login.title'), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(context.tr('login.subtitle'), style: const TextStyle(color: AppColors.textSecondary)),
              const SizedBox(height: 28),
              AppTextField(
                label: context.tr('login.email'),
                controller: _email,
                hint: context.tr('login.emailHint'),
                prefixIcon: Icons.alternate_email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                validator: Validators.email,
              ),
              PasswordField(label: context.tr('login.password'), controller: _password, validator: Validators.required),
              Row(children: [
                SizedBox(
                  height: 24,
                  width: 24,
                  child: Checkbox(value: _remember, onChanged: (v) => setState(() => _remember = v ?? false)),
                ),
                const SizedBox(width: 8),
                Text(context.tr('login.rememberMe')),
                const Spacer(),
                TextButton(onPressed: () => context.push(Routes.forgotPassword), child: Text(context.tr('login.forgot'))),
              ]),
              const SizedBox(height: 16),
              LoadingButton(label: context.tr('login.signIn'), loading: _loading, onPressed: _submit),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: () => context.push(Routes.register), child: Text(context.tr('login.register'))),
              const SizedBox(height: 20),
              Row(children: [
                const Expanded(child: Divider()),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(context.tr('login.or'), style: const TextStyle(color: AppColors.textHint, fontSize: 12)),
                ),
                const Expanded(child: Divider()),
              ]),
              const SizedBox(height: 20),
              // UC004 / BR07: Quick Login shown when enabled on this device.
              if (settings.quickLoginEnabled) ...[
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: AppColors.dark),
                  onPressed: () => quickLogin(context, ref),
                  icon: const Icon(Icons.fingerprint),
                  label: Text(context.tr('login.quick')),
                ),
                const SizedBox(height: 12),
              ],
              _SocialButton(
                icon: Icons.g_mobiledata,
                label: context.tr('login.google'),
                onTap: () => continueWithProvider(context, ref, ExternalProvider.google),
              ),
              const SizedBox(height: 12),
              _SocialButton(
                icon: Icons.apple,
                label: context.tr('login.apple'),
                onTap: () => continueWithProvider(context, ref, ExternalProvider.apple),
              ),
              const SizedBox(height: 12),
              TextButton(onPressed: () => context.go(Routes.home), child: Text(context.tr('login.continueAsGuest'))),
            ]),
          ),
        ),
      ),
    );
  }
}

class _SocialButton extends StatelessWidget {
  const _SocialButton({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textPrimary,
          side: const BorderSide(color: AppColors.border),
        ),
        onPressed: onTap,
        icon: Icon(icon, size: 26),
        label: Text(label),
      );
}
