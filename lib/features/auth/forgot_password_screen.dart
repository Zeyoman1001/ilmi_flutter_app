import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/router/app_router.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/common.dart';
import '../../data/models/auth_models.dart';
import 'authflow_widgets.dart';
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

  /// Top-bar X: leave the reset flow.
  void _exit() => context.canPop() ? context.pop() : context.go(Routes.login);

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        appBar: AuthFlowHeader(
          title: context.tr('authx.resetPassword'),
          step: _step + 1,
          total: 3,
          onBack: _back,
          onClose: _exit,
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: switch (_step) {
              0 => Form(
                  key: _emailForm,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    AuthQuestion(title: context.tr('authx.forgot.heading'), subtitle: context.tr('forgot.subtitle')),
                    AuthTextField(
                      label: context.tr('field.email'),
                      controller: _email,
                      required: true,
                      keyboardType: TextInputType.emailAddress,
                      validator: Validators.email,
                    ),
                  ]),
                ),
              1 => OtpPanel(
                  email: _email.text.trim(),
                  titleKey: 'authx.otp.heading',
                  onVerify: (code) async => setState(() {
                    _code = code;
                    _step = 2;
                  }),
                  onResend: () => ref.read(authRepositoryProvider).resendOtp(OtpPurpose.passwordReset, _email.text.trim()),
                ),
              _ => Form(
                  key: _passForm,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    AuthQuestion(title: context.tr('authx.forgot.newHeading'), subtitle: context.tr('password.policy')),
                    AuthPasswordField(
                      label: context.tr('forgot.newPassword'),
                      controller: _password,
                      validator: Validators.password,
                    ),
                    AuthPasswordField(
                      label: context.tr('forgot.confirmPassword'),
                      controller: _confirm,
                      validator: (v) => v != _password.text ? 'validation.passwordMismatch' : null,
                    ),
                  ]),
                ),
            },
          ),
        ),
        bottomNavigationBar: _step == 1
            ? null
            : AuthBottomBar(
                child: _step == 0
                    ? LoadingButton(label: context.tr('forgot.send').toUpperCase(), loading: _loading, onPressed: _send)
                    : LoadingButton(label: context.tr('forgot.reset').toUpperCase(), loading: _loading, onPressed: _reset),
              ),
      ),
    );
  }
}
