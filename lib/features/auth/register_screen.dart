import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/providers.dart';
import '../../core/router/app_router.dart';
import '../../core/services/social_auth_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/form_fields.dart';
import '../../data/models/auth_models.dart';
import '../../data/models/user_models.dart';
import 'auth_flows.dart';
import 'otp_screen.dart';

final _disabilityTypesProvider = FutureProvider.autoDispose<List<DisabilityType>>(
    (ref) => ref.watch(lookupRepositoryProvider).disabilityTypes());

/// UC002 Register.
///
/// The backend's `POST /auth/register/request` needs every field before it
/// sends the OTP, so the order is: details -> about you -> accessibility &
/// terms (request) -> verify email. The password is generated server-side
/// and emailed (BR10).
///
/// Social sign-up (ALT003/ALT004) passes [social]: the email is prefilled
/// and read-only, and the last step calls `register/external` instead (no OTP).
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key, this.social});
  final SocialAccount? social;

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _data = RegistrationData();
  final _forms = List.generate(3, (_) => GlobalKey<FormState>());
  final _email = TextEditingController();
  final _mobile = TextEditingController();
  final _first = TextEditingController();
  final _last = TextEditingController();
  int _step = 0;
  bool _loading = false;
  bool _declare = false;
  bool _termsError = false;
  OtpRequested? _otp;

  bool get _isSocial => widget.social != null;
  int get _total => _isSocial ? 3 : 4;

  @override
  void initState() {
    super.initState();
    final s = widget.social;
    if (s != null) {
      _data
        ..provider = s.provider
        ..idToken = s.idToken;
      _email.text = s.email;
      _first.text = s.firstName ?? '';
      _last.text = s.lastName ?? '';
    }
  }

  @override
  void dispose() {
    for (final c in [_email, _mobile, _first, _last]) {
      c.dispose();
    }
    super.dispose();
  }

  void _back() {
    if (_step == 0) {
      context.pop();
    } else {
      setState(() => _step--);
    }
  }

  bool _validate() {
    final ok = _forms[_step].currentState?.validate() ?? true;
    if (!ok) showMessage(context, 'GSR06', kind: MessageKind.error);
    return ok;
  }

  void _next() {
    if (!_validate()) return;
    if (_step == 0) {
      _data
        ..email = _email.text.trim()
        ..mobileNationalNumber = _mobile.text.trim();
    } else if (_step == 1) {
      _data
        ..firstName = _first.text.trim()
        ..lastName = _last.text.trim();
    }
    setState(() => _step++);
  }

  Future<void> _submit() async {
    final termsOk = _data.acceptedTerms;
    final a11yOk = !_declare || _data.disabilityTypeIds.isNotEmpty;
    setState(() => _termsError = !termsOk);
    if (!termsOk || !a11yOk) {
      showMessage(context, termsOk ? 'validation.disabilityType' : 'validation.acceptTerms', kind: MessageKind.error);
      return;
    }
    if (!_declare) _data.disabilityTypeIds = const [];
    _data.language = context.lang;
    setState(() => _loading = true);
    final repo = ref.read(authRepositoryProvider);
    try {
      if (_isSocial) {
        final deviceId = await ref.read(sessionStorageProvider).deviceId();
        final session = await repo.registerExternal(_data, deviceId: deviceId);
        if (mounted) await completeLogin(context, ref, session);
      } else {
        _otp = await repo.requestRegistration(_data);
        if (mounted) setState(() => _step = 3);
      }
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _verify(String code) async {
    final result = await ref.read(authRepositoryProvider).verifyRegistration(_data.email, code);
    if (!mounted) return;
    showMessage(context, 'INF001');
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.mark_email_read_outlined, color: AppColors.primary),
        content: Text(ctx.tr(result.passwordEmailed ? 'register.passwordEmailed' : 'register.passwordNotEmailed'),
            textAlign: TextAlign.center),
        actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.tr('common.signIn')))],
      ),
    );
    if (mounted) context.go(Routes.login);
  }

  @override
  Widget build(BuildContext context) {
    final titles = ['register.details', 'register.about', 'register.terms', 'register.verify'];
    final key = titles[_step];
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        appBar: StepHeader(
          title: context.tr(_isSocial && _step == 0 ? 'register.completeProfile' : '$key.title'),
          subtitle: context.tr('$key.subtitle'),
          step: _step + 1,
          total: _total,
          onBack: _back,
        ),
        body: SafeArea(
          child: switch (_step) {
            0 => _detailsStep(),
            1 => _aboutStep(),
            2 => _termsStep(),
            _ => SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: OtpPanel(
                  email: _data.email,
                  initial: _otp,
                  showTitle: false,
                  onVerify: _verify,
                  onResend: () => ref.read(authRepositoryProvider).resendOtp(OtpPurpose.registration, _data.email),
                ),
              ),
          },
        ),
        bottomNavigationBar: _step < 3
            ? BottomAction(
                child: LoadingButton(
                  label: context.tr(_step == 2 ? 'register.create' : 'common.continue'),
                  loading: _loading,
                  onPressed: _step == 2 ? _submit : _next,
                ),
              )
            : null,
      ),
    );
  }

  Widget _scroll(int index, List<Widget> children) => SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _forms[index],
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
        ),
      );

  Widget _detailsStep() => _scroll(0, [
        DateField(
          label: context.tr('field.dob'),
          value: _data.dateOfBirth,
          onChanged: (d) => setState(() => _data.dateOfBirth = d),
          validatorKey: Validators.registrationDob, // BR01: 13+ (ERR004 / ERR017)
          lastDate: DateTime.now(),
        ),
        MobileField(
          countryId: _data.mobileCountryId,
          onCountryChanged: (id) => setState(() => _data.mobileCountryId = id),
          controller: _mobile,
          validator: (v) => Validators.mobile(v, _data.mobileCountryId),
        ),
        AppTextField(
          label: context.tr('field.email'),
          controller: _email,
          required: true,
          helper: _isSocial ? null : context.tr('field.emailHelp'),
          readOnly: _isSocial,
          enabled: !_isSocial,
          prefixIcon: Icons.alternate_email,
          keyboardType: TextInputType.emailAddress,
          maxLength: 250,
          validator: Validators.email,
        ),
      ]);

  Widget _aboutStep() => _scroll(1, [
        AppTextField(
          label: context.tr('field.firstName'),
          controller: _first,
          required: true,
          maxLength: 250,
          validator: Validators.name,
          textInputAction: TextInputAction.next,
        ),
        AppTextField(
          label: context.tr('field.lastName'),
          controller: _last,
          required: true,
          maxLength: 250,
          validator: Validators.name,
        ),
        GenderField(value: _data.gender, onChanged: (g) => setState(() => _data.gender = g)),
      ]);

  Widget _termsStep() {
    final types = ref.watch(_disabilityTypesProvider);
    return _scroll(2, [
      SectionCard(
        icon: Icons.accessibility_new,
        title: context.tr('settings.accessibility'),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(context.tr('register.a11y.intro'), style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          const SizedBox(height: 8),
          CheckTile(
            value: _declare,
            onChanged: (v) => setState(() => _declare = v),
            title: context.tr('register.a11y.declare'),
            subtitle: context.tr('register.a11y.declareHint'),
          ),
          if (_declare) ...[
            const SizedBox(height: 8),
            FieldLabel(context.tr('register.a11y.type'), required: true),
            AsyncView<List<DisabilityType>>(
              value: types,
              onRetry: () => ref.invalidate(_disabilityTypesProvider),
              data: (list) => Wrap(spacing: 8, runSpacing: 8, children: [
                for (final t in list)
                  FilterChip(
                    label: Text(t.name(context.lang)),
                    selected: _data.disabilityTypeIds.contains(t.id),
                    onSelected: (sel) => setState(() {
                      final ids = [..._data.disabilityTypeIds];
                      sel ? ids.add(t.id) : ids.remove(t.id);
                      _data.disabilityTypeIds = ids;
                    }),
                  ),
              ]),
            ),
            CheckTile(
              value: _data.notifySpecialNeeds,
              onChanged: (v) => setState(() => _data.notifySpecialNeeds = v),
              title: context.tr('register.a11y.notify'),
            ),
          ],
        ]),
      ),
      const SizedBox(height: 16),
      Text(context.tr('register.terms.section'),
          style: const TextStyle(fontSize: 12, letterSpacing: 1, fontWeight: FontWeight.w700, color: AppColors.textHint)),
      const SizedBox(height: 8),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          onPressed: _showTerms,
          icon: const Icon(Icons.description_outlined),
          label: Text(context.tr('register.terms.read')),
        ),
      ),
      CheckTile(
        value: _data.acceptedTerms,
        required: true,
        error: _termsError,
        onChanged: (v) => setState(() {
          _data.acceptedTerms = v;
          _termsError = false;
        }),
        title: context.tr('register.terms.accept'),
      ),
      CheckTile(
        value: _data.newsletterOptIn,
        onChanged: (v) => setState(() => _data.newsletterOptIn = v),
        title: context.tr('register.newsletter'),
        subtitle: context.tr('register.newsletterHint'),
      ),
    ]);
  }

  void _showTerms() => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (ctx) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.7,
          builder: (_, controller) => ListView(controller: controller, padding: const EdgeInsets.all(24), children: [
            Text(ctx.tr('terms.title'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            // TODO(cms): load the Terms & Conditions from the CMS.
            Text(ctx.tr('terms.body')),
          ]),
        ),
      );
}
