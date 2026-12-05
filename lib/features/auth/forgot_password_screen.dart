import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/router/app_router.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/form_fields.dart';
import '../../data/models/auth_models.dart';
import 'otp_screen.dart';

/// UC005 Forgot password: email -> code -> new password.
///
/// The backend validates the code only on `reset-password`, so the OTP step
/// just captures it; an ERR003 on reset sends the user back to that step.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});
  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _emailForm = GlobalKey<FormState>();
  final _passForm = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  int _step = 0;
  String _code = '';
  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _back() => _step == 0 ? context.pop() : setState(() => _step--);

  Future<void> _send() async {
    if (!_emailForm.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await ref.read(authRepositoryProvider).forgotPassword(_email.text.trim());
      if (mounted) setState(() => _step = 1);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _reset() async {
    if (!_passForm.currentState!.validate()) {
      showMessage(context, 'GSR06', kind: MessageKind.error);
      return;
    }
    if (!await confirm(context, 'CON002')) return;
    setState(() => _loading = true);
    try {
      await ref.read(authRepositoryProvider).resetPassword(_email.text.trim(), _code, _password.text);
      if (!mounted) return;
      showMessage(context, 'INF002');
      context.go(Routes.login);
    } on AppException catch (e) {
      if (!mounted) return;
      showError(context, e);
      if (e.messageKey == 'ERR003') setState(() => _step = 1);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        appBar: StepHeader(
          title: context.tr('forgot.title'),
          subtitle: _step == 0 ? context.tr('forgot.subtitle') : null,
          step: _step + 1,
          total: 3,
          onBack: _back,
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: switch (_step) {
              0 => Form(
                  key: _emailForm,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    AppTextField(
                      label: context.tr('field.email'),
                      controller: _email,
                      required: true,
                      prefixIcon: Icons.alternate_email,
                      keyboardType: TextInputType.emailAddress,
                      validator: Validators.email,
                    ),
                    const SizedBox(height: 8),
                    LoadingButton(label: context.tr('forgot.send'), loading: _loading, onPressed: _send),
                  ]),
                ),
              1 => OtpPanel(
                  email: _email.text.trim(),
                  onVerify: (code) async => setState(() {
                    _code = code;
                    _step = 2;
                  }),
                  onResend: () => ref.read(authRepositoryProvider).resendOtp(OtpPurpose.passwordReset, _email.text.trim()),
                ),
              _ => Form(
                  key: _passForm,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    PasswordField(
                      label: context.tr('forgot.newPassword'),
                      controller: _password,
                      helper: context.tr('password.policy'),
                      validator: Validators.password,
                    ),
                    PasswordField(
                      label: context.tr('forgot.confirmPassword'),
                      controller: _confirm,
                      validator: (v) => v != _password.text ? 'validation.passwordMismatch' : null,
                    ),
                    const SizedBox(height: 8),
                    LoadingButton(label: context.tr('forgot.reset'), loading: _loading, onPressed: _reset),
                  ]),
                ),
            },
          ),
        ),
      ),
    );
  }
}
