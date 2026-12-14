import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/providers.dart';
import '../../core/state/auth_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/form_fields.dart';
import '../../data/models/auth_models.dart';
import '../../data/models/family_models.dart';
import '../../data/models/user_models.dart';
import '../auth/otp_screen.dart';
import 'family_widgets.dart';

final _typesProvider = FutureProvider.autoDispose<List<DisabilityType>>((ref) => ref.watch(lookupRepositoryProvider).disabilityTypes());

/// UC013 Add dependent: form -> OTP sent to the parent's email -> created.
/// The parent gains the Parent rule on the first dependent (BR).
class AddDependentScreen extends ConsumerStatefulWidget {
  const AddDependentScreen({super.key});
  @override
  ConsumerState<AddDependentScreen> createState() => _AddDependentScreenState();
}

class _AddDependentScreenState extends ConsumerState<AddDependentScreen> {
  final _form = GlobalKey<FormState>();
  var _req = AddDependentRequest();
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _email = TextEditingController();
  final _mobile = TextEditingController();
  bool _loading = false;
  bool _dirty = false;
  OtpRequested? _otp; // non-null -> OTP step

  @override
  void dispose() {
    for (final c in [_first, _last, _email, _mobile]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) {
      showMessage(context, 'GSR06', kind: MessageKind.error);
      return;
    }
    _req
      ..firstName = _first.text
      ..lastName = _last.text
      ..email = _email.text
      ..mobileNationalNumber = _mobile.text;
    setState(() => _loading = true);
    try {
      final otp = await ref.read(familyRepositoryProvider).requestAddDependent(_req);
      if (mounted) setState(() => _otp = otp);
    } catch (e) {
      if (mounted) showError(context, e); // ERR024 duplicate dependent, ERR001 ...
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _verify(String code) async {
    await ref.read(familyRepositoryProvider).verifyAddDependent(_req, code);
    await ref.read(authControllerProvider.notifier).refreshProfile(); // Parent rule
    if (!mounted) return;
    showMessage(context, 'INF006');
    final again = await showFamilySheet<bool>(
      context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Center(
            child: Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(color: AppColors.lime400, shape: BoxShape.circle),
              child: const Icon(Icons.check_rounded, size: 34, color: AppColors.navy500),
            ),
          ),
          const SizedBox(height: 24),
          Text(ctx.tr('familyx.createdTitle'), textAlign: TextAlign.center, style: AppFonts.heading(20, height: 1.2)),
          const SizedBox(height: 12),
          Text(ctx.tr('INF006'),
              textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, height: 20 / 14, color: FamilyStyle.textSecondary)),
          const SizedBox(height: 24),
          FamilyButton(label: ctx.tr('family.addAnother'), outlined: true, onPressed: () => Navigator.pop(ctx, true)),
          const SizedBox(height: 8),
          FamilyButton(label: ctx.tr('common.done'), onPressed: () => Navigator.pop(ctx, false)),
        ]),
      ),
    );
    if (!mounted) return;
    if (again ?? false) {
      for (final c in [_first, _last, _email, _mobile]) {
        c.clear();
      }
      setState(() {
        _req = AddDependentRequest();
        _otp = null;
        _dirty = false;
      });
    } else {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_dirty && _otp == null,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (_otp != null) {
          setState(() => _otp = null);
          return;
        }
        if (await confirm(context, 'CON006') && context.mounted) context.pop();
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: FamilyTopBar(
          title: context.tr('familyx.addChild'),
          color: Colors.white,
          onBack: () => Navigator.maybePop(context),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              FamilyProgress(step: _otp == null ? 1 : 2, total: 2),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: FamilyHeading(
                  title: context.tr(_otp == null ? 'familyx.createTitle' : 'otp.title'),
                  subtitle: _otp == null ? context.tr('familyx.createSubtitle') : null,
                ),
              ),
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _otp != null
                    ? OtpPanel(
                        email: _req.email, // the code goes to the dependent's email
                        initial: _otp,
                        showTitle: false,
                        onVerify: _verify,
                        // Re-submitting the form re-issues the code (otp/resend does not cover dependents).
                        onResend: () => ref.read(familyRepositoryProvider).requestAddDependent(_req),
                      )
                    : Form(
                        key: _form,
                        onChanged: () => _dirty = true,
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          AppTextField(
                              label: context.tr('field.firstName'),
                              controller: _first,
                              required: true,
                              maxLength: 250,
                              validator: Validators.name),
                          AppTextField(
                              label: context.tr('field.lastName'),
                              controller: _last,
                              required: true,
                              maxLength: 250,
                              validator: Validators.name),
                          DateField(
                            label: context.tr('field.dob'),
                            value: _req.dateOfBirth,
                            helper: context.tr('family.dobHint'),
                            onChanged: (d) => setState(() => _req.dateOfBirth = d),
                            validatorKey: Validators.dependentDob, // ERR011
                            lastDate: DateTime.now(),
                          ),
                          GenderField(value: _req.gender, onChanged: (g) => setState(() => _req.gender = g)),
                          AppTextField(
                            label: context.tr('field.email'),
                            controller: _email,
                            required: true,
                            helper: context.tr('family.emailHint'),
                            keyboardType: TextInputType.emailAddress,
                            maxLength: 250,
                            validator: Validators.email,
                          ),
                          // GSR013: the dependent may share the parent's mobile.
                          MobileField(
                            countryId: _req.mobileCountryId,
                            onCountryChanged: (id) => setState(() => _req.mobileCountryId = id),
                            controller: _mobile,
                            validator: (v) => Validators.mobile(v, _req.mobileCountryId),
                          ),
                          FieldLabel(context.tr('profile.accessibilityNeed')),
                          ref.watch(_typesProvider).when(
                                loading: () => const LinearProgressIndicator(),
                                error: (_, __) => Text(context.tr('INF005')),
                                data: (types) => Wrap(spacing: 8, runSpacing: 8, children: [
                                  for (final t in types)
                                    FilterChip(
                                      label: Text(t.name(context.lang)),
                                      selected: _req.disabilityTypeIds.contains(t.id),
                                      onSelected: (sel) => setState(() {
                                        _dirty = true;
                                        final ids = [..._req.disabilityTypeIds];
                                        sel ? ids.add(t.id) : ids.remove(t.id);
                                        _req.disabilityTypeIds = ids;
                                      }),
                                    ),
                                ]),
                              ),
                        ]),
                      ),
              ),
            ]),
          ),
        ),
        bottomNavigationBar: _otp == null
            ? FamilyBottomBar(children: [
                FamilyButton(label: context.tr('familyx.sendCode'), loading: _loading, onPressed: _submit),
              ])
            : null,
      ),
    );
  }
}
