import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../core/l10n/app_localizations.dart';
import '../../core/providers.dart';
import '../../core/router/app_router.dart';
import '../../core/state/auth_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/form_fields.dart';
import '../../data/models/user_models.dart';
import 'account_widgets.dart';

final _accessibilityNeedsProvider = FutureProvider.autoDispose<List<DisabilityType>>(
    (ref) => ref.watch(profileRepositoryProvider).getAccessibilityNeeds());

/// UC007 View account / profile (Figma "My profile"). Editable: first/last
/// name, gender (pencil). Email, mobile and date of birth are read-only (lock).
/// The avatar is changed from the account screen header.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});
  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _form = GlobalKey<FormState>();
  final _first = TextEditingController();
  final _last = TextEditingController();
  String? _gender;
  bool _editing = false;
  bool _saving = false;

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    super.dispose();
  }

  void _startEdit(UserProfile p) => setState(() {
        _first.text = p.firstName;
        _last.text = p.lastName;
        _gender = p.gender;
        _editing = true;
      });

  Future<void> _save(UserProfile p) async {
    if (!_form.currentState!.validate()) {
      showMessage(context, 'GSR06', kind: MessageKind.error);
      return;
    }
    setState(() => _saving = true);
    try {
      final updated = await ref.read(profileRepositoryProvider).updateMe(UpdateProfileRequest(
            firstName: _first.text.trim(),
            lastName: _last.text.trim(),
            gender: _gender,
            avatarId: p.avatarId,
          ));
      ref.read(authControllerProvider.notifier).setProfile(updated);
      if (!mounted) return;
      setState(() => _editing = false);
      showMessage(context, 'profile.saved');
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// UC015 Self unlink (adults linked to a parent).
  Future<void> _selfUnlink() async {
    if (!await confirm(context, 'CON007', destructive: true, icon: Icons.link_off)) return;
    try {
      await ref.read(profileRepositoryProvider).selfUnlink();
      await ref.read(authControllerProvider.notifier).refreshProfile();
      if (mounted) showMessage(context, 'INF010');
    } catch (e) {
      if (mounted) showError(context, e); // ERR021 / ERR022
    }
  }

  Future<void> _cancelEdit() async {
    if (await confirm(context, 'CON006')) setState(() => _editing = false);
  }

  @override
  Widget build(BuildContext context) {
    final p = ref.watch(authControllerProvider).profile;
    if (p == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final lang = context.lang;
    final status = switch (p.accountStatus) {
      AccountStatus.active => ('profile.active', AppColors.success),
      AccountStatus.pendingActivation => ('profile.pending', AppColors.warning),
      AccountStatus.deactivated => ('profile.deactivated', AppColors.danger),
    };
    final gender = context.tr(switch (p.gender) { 'Male' => 'common.male', 'Female' => 'common.female', _ => 'common.notSelected' });
    final edit = _saving ? null : () => _startEdit(p);

    return PopScope(
      canPop: !_editing,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        await _cancelEdit();
      },
      child: Scaffold(
        backgroundColor: AppColors.surface,
        appBar: AcctTopBar(title: context.tr('profile.title')),
        body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 32), children: [
          AcctSectionTitle(
            context.tr('acct.personalDetails'),
            trailing: Tag(context.tr(status.$1), color: status.$2.withValues(alpha: 0.12), textColor: status.$2),
          ),
          if (_editing)
            Container(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              decoration: BoxDecoration(color: acctFill, borderRadius: BorderRadius.circular(AppRadius.s)),
              child: Form(
                key: _form,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  AppTextField(label: context.tr('field.firstName'), controller: _first, required: true, maxLength: 250, validator: Validators.name),
                  AppTextField(label: context.tr('field.lastName'), controller: _last, required: true, maxLength: 250, validator: Validators.name),
                  GenderField(value: _gender, onChanged: (g) => setState(() => _gender = g)),
                  Row(children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(56),
                          foregroundColor: AppColors.navy500,
                          side: const BorderSide(color: AppColors.navy400),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.s)),
                          textStyle: AppFonts.heading(14),
                        ),
                        onPressed: _cancelEdit,
                        child: Text(context.tr('common.cancel').toUpperCase()),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: LoadingButton(label: context.tr('common.save').toUpperCase(), loading: _saving, onPressed: () => _save(p)),
                    ),
                  ]),
                ]),
              ),
            )
          else
            AcctGroup(children: [
              AcctField(label: context.tr('field.firstName'), value: p.firstName, onEdit: edit),
              AcctField(label: context.tr('field.lastName'), value: p.lastName, onEdit: edit),
              AcctField(
                label: context.tr('field.dob'),
                value: p.dateOfBirth == null ? '-' : DateFormat.yMMMd(lang).format(p.dateOfBirth!),
                locked: true,
              ),
              AcctField(label: context.tr('field.gender'), value: gender, onEdit: edit),
            ]),
          AcctSectionTitle(context.tr('acct.contactDetails')),
          AcctGroup(children: [
            // TODO(UC007): email change (OTP purpose EmailChange) for non-social accounts.
            AcctField(label: context.tr('field.email'), value: p.email, locked: true),
            // TODO(UC007): mobile change -> INF011.
            AcctField(label: context.tr('field.mobile'), value: p.mobileE164 ?? '-', locked: true),
          ]),
          AcctSectionTitle(context.tr('profile.accessibilityNeed')),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: acctFill, borderRadius: BorderRadius.circular(AppRadius.s)),
            child: ref.watch(_accessibilityNeedsProvider).when(
                  loading: () => const LinearProgressIndicator(),
                  error: (_, __) => Text(context.tr('INF005')),
                  data: (list) => list.isEmpty
                      ? Text(context.tr('profile.notDeclared'), style: const TextStyle(fontSize: 15, color: AppColors.textSecondary))
                      : Wrap(spacing: 8, runSpacing: 8, children: [
                          for (final t in list) Tag(t.name(lang), color: AppColors.surface, textColor: AppColors.navy700),
                        ]),
                ),
          ),
          if (p.qrCode != null || !p.isExternalAccount || p.canSelfUnlink) ...[
            AcctSectionTitle(context.tr('profile.security')),
            if (p.qrCode != null)
              AcctOutlinedRow(
                leading: const SvgIcon('ic_qr', size: 22, color: AppColors.navy500),
                label: context.tr('profile.qr'),
                subtitle: p.qrCode,
                onTap: () => showAcctQrSheet(context, p.qrCode!),
              ),
            if (!p.isExternalAccount)
              AcctOutlinedRow(
                leading: const Icon(Icons.password, size: 22, color: AppColors.navy500),
                label: context.tr('changePassword.title'),
                onTap: () => context.push(Routes.changePassword),
              ),
            if (p.canSelfUnlink)
              AcctOutlinedRow(
                leading: const Icon(Icons.link_off, size: 22, color: AppColors.danger),
                label: context.tr('profile.unlink'),
                trailing: const SizedBox.shrink(),
                onTap: _selfUnlink,
              ),
          ],
        ]),
      ),
    );
  }
}
