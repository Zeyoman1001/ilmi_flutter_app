import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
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
/// Figma: "log V2" (Registration | Login | Onboarding page).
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
  bool _hidePassword = true;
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
    final canPop = context.canPop();
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(children: [
          // Figma topBar: round back button, centred uppercase title, settings.
          SizedBox(
            width: double.infinity, // without it the Stack shrinks to the title and the buttons overlap it
            height: 56,
            child: Stack(alignment: Alignment.center, children: [
              Text(context.tr('entry.logIn').toUpperCase(), style: AppFonts.heading(14, color: AppColors.navy500)),
              if (canPop)
                PositionedDirectional(
                  start: 16,
                  child: _RoundIconButton(
                    tooltip: context.tr('entry.back'),
                    icon: Directionality.of(context) == TextDirection.rtl ? Icons.chevron_right : Icons.chevron_left,
                    onTap: () => context.pop(),
                  ),
                ),
              PositionedDirectional(
                end: 16,
                child: _RoundIconButton(
                  tooltip: context.tr('settings.title'),
                  icon: Icons.settings_outlined,
                  onTap: () => context.push(Routes.settings),
                ),
              ),
            ]),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 24, 16, 24),
              child: Form(
                key: _form,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Center(
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        color: AppColors.navy400,
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: [BoxShadow(color: AppColors.navy400.withValues(alpha: 0.12), blurRadius: 24, offset: const Offset(0, 8))],
                      ),
                      alignment: Alignment.center,
                      child: Semantics(
                        label: 'ilmi',
                        child: SvgPicture.asset('$figmaAsset/logo.svg', width: 82),
                      ),
                    ),
                  ),
                  const SizedBox(height: 48),
                  _EntryField(
                    label: context.tr('login.email'),
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.email],
                    validator: Validators.email,
                  ),
                  const SizedBox(height: 16),
                  _EntryField(
                    label: context.tr('login.password'),
                    controller: _password,
                    obscure: _hidePassword,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.password],
                    onSubmitted: (_) => _submit(),
                    validator: Validators.required,
                    suffix: IconButton(
                      tooltip: context.tr(_hidePassword ? 'password.show' : 'password.hide'),
                      icon: Icon(_hidePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                          size: 22, color: AppColors.iconSecondary),
                      onPressed: () => setState(() => _hidePassword = !_hidePassword),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(children: [
                    _UnderlinedLink(
                      label: context.tr('entry.login.forgot'),
                      onPressed: () => context.push(Routes.forgotPassword),
                    ),
                    const Spacer(),
                    InkWell(
                      borderRadius: BorderRadius.circular(AppRadius.xs),
                      onTap: () => setState(() => _remember = !_remember),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          SizedBox(
                            height: 24,
                            width: 24,
                            child: Checkbox(value: _remember, onChanged: (v) => setState(() => _remember = v ?? false)),
                          ),
                          const SizedBox(width: 8),
                          Text(context.tr('login.rememberMe'),
                              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                        ]),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 16),
                  LoadingButton(
                    label: context.tr('entry.logIn').toUpperCase(),
                    icon: Icons.login,
                    loading: _loading,
                    onPressed: _submit,
                  ),
                  const SizedBox(height: 28),
                  Text(context.tr('entry.login.orContinue'),
                      textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
                  const SizedBox(height: 16),
                  Row(children: [
                    Expanded(
                      child: _SocialButton(
                        label: context.tr('login.apple'),
                        onTap: () => continueWithProvider(context, ref, ExternalProvider.apple),
                        child: const Icon(Icons.apple, size: 28, color: Colors.black),
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: _SocialButton(
                        label: context.tr('login.google'),
                        onTap: () => continueWithProvider(context, ref, ExternalProvider.google),
                        child: SvgPicture.asset('$figmaAsset/entry_google.svg', width: 24, height: 24),
                      ),
                    ),
                    // UC004 / BR07: Quick Login shown when enabled on this device.
                    if (settings.quickLoginEnabled) ...[
                      const SizedBox(width: 9),
                      Expanded(
                        child: _SocialButton(
                          label: context.tr('login.quick'),
                          onTap: () => quickLogin(context, ref),
                          child: SvgPicture.asset(
                            '$figmaAsset/logo.svg',
                            width: 28,
                            colorFilter: const ColorFilter.mode(AppColors.lavender400, BlendMode.srcIn),
                          ),
                        ),
                      ),
                    ],
                  ]),
                  const SizedBox(height: 32),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(context.tr('entry.login.noAccount'),
                          style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
                      const SizedBox(width: 4),
                      _UnderlinedLink(
                        label: context.tr('entry.login.registerNow'),
                        onPressed: () => context.push(Routes.register),
                      ),
                    ],
                  ),
                  Center(
                    child: _UnderlinedLink(
                      label: context.tr('login.continueAsGuest'),
                      onPressed: () => context.go(Routes.home),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Figma text field: outlined, 56 high, label inside (floats when filled).
class _EntryField extends StatelessWidget {
  const _EntryField({
    required this.label,
    required this.controller,
    this.validator,
    this.keyboardType,
    this.textInputAction,
    this.obscure = false,
    this.suffix,
    this.autofillHints,
    this.onSubmitted,
  });

  final String label;
  final TextEditingController controller;
  final KeyValidator? validator;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool obscure;
  final Widget? suffix;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      autofillHints: autofillHints,
      onFieldSubmitted: onSubmitted,
      maxLength: 250, // GSR04
      style: const TextStyle(fontSize: 16, color: AppColors.textPrimary),
      validator: validator == null
          ? null
          : (v) {
              final key = validator!(v);
              return key == null ? null : l.t(key);
            },
      decoration: InputDecoration(
        // Both login fields are mandatory: mark them (*) like the other auth forms (GSR06).
        label: Text.rich(TextSpan(text: label, children: [
          TextSpan(text: ' *', style: TextStyle(color: AppColors.requiredMark)),
        ])),
        labelStyle: const TextStyle(fontSize: 16, color: AppColors.textSecondary),
        counterText: '',
        errorMaxLines: 3,
        suffixIcon: suffix,
        contentPadding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 16),
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.icon, required this.tooltip, required this.onTap});
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: Material(
          color: AppColors.navyTint,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(width: tapSize(context), height: tapSize(context), child: Icon(icon, size: 22, color: AppColors.navy500)),
          ),
        ),
      );
}

/// Uppercase, underlined navy text link ("FORGOT PASSWORD", "REGISTER NOW").
class _UnderlinedLink extends StatelessWidget {
  const _UnderlinedLink({required this.label, required this.onPressed});
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.navy500,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          minimumSize: const Size(48, 40),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        onPressed: onPressed,
        child: Text(
          label.toUpperCase(),
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            decoration: TextDecoration.underline,
            decorationColor: AppColors.navy500,
          ),
        ),
      );
}

/// Square-ish outlined social tile (icon only; label used for semantics).
class _SocialButton extends StatelessWidget {
  const _SocialButton({required this.label, required this.onTap, required this.child});
  final String label;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: Tooltip(
          message: label,
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
              padding: EdgeInsets.zero,
              side: const BorderSide(color: AppColors.iconSecondary),
            ),
            onPressed: onTap,
            child: child,
          ),
        ),
      );
}
