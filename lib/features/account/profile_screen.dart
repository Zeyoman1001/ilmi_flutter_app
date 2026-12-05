import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/providers.dart';
import '../../core/router/app_router.dart';
import '../../core/state/auth_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/form_fields.dart';
import '../../data/models/user_models.dart';

final _accessibilityNeedsProvider = FutureProvider.autoDispose<List<DisabilityType>>(
    (ref) => ref.watch(profileRepositoryProvider).getAccessibilityNeeds());

/// UC007 View account / profile. Editable: avatar, first/last name, gender.
/// Email, mobile and date of birth are read-only (lock icon).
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

  Future<void> _save(UserProfile p, {int? avatarId}) async {
    if (avatarId == null && !_form.currentState!.validate()) {
      showMessage(context, 'GSR06', kind: MessageKind.error);
      return;
    }
    setState(() => _saving = true);
    try {
      final updated = await ref.read(profileRepositoryProvider).updateMe(UpdateProfileRequest(
            firstName: avatarId == null ? _first.text.trim() : p.firstName,
            lastName: avatarId == null ? _last.text.trim() : p.lastName,
            gender: avatarId == null ? _gender : p.gender,
            avatarId: avatarId ?? p.avatarId,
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

  Future<void> _pickAvatar(UserProfile p) async {
    final id = await showAvatarPicker(context, p.avatarId);
    if (id != null && id != p.avatarId) await _save(p, avatarId: id);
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

    return PopScope(
      canPop: !_editing,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await confirm(context, 'CON006')) setState(() => _editing = false);
      },
      child: Scaffold(
        appBar: AppBar(title: Text(context.tr('profile.title'))),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          Center(
            child: Column(children: [
              AvatarView(avatarId: p.avatarId, size: 96, onEdit: _saving ? null : () => _pickAvatar(p)),
              const SizedBox(height: 12),
              Text(p.fullName, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Tag(context.tr(status.$1), color: status.$2.withValues(alpha: 0.12), textColor: status.$2),
            ]),
          ),
          const SizedBox(height: 20),
          if (p.qrCode != null)
            SectionCard(
              icon: Icons.qr_code_2,
              title: context.tr('profile.qr'),
              child: Column(children: [
                QrImageView(data: p.qrCode!, size: 180),
                SelectableText(p.qrCode!, style: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 3)),
                const SizedBox(height: 6),
                Text(context.tr('profile.qrHint'), textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ]),
            ),
          const SizedBox(height: 16),
          SectionCard(
            icon: Icons.badge_outlined,
            title: context.tr('profile.personal'),
            trailing: _editing
                ? null
                : IconButton(tooltip: context.tr('common.edit'), icon: const Icon(Icons.edit_outlined), onPressed: () => _startEdit(p)),
            child: _editing
                ? Form(
                    key: _form,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      AppTextField(label: context.tr('field.firstName'), controller: _first, required: true, maxLength: 250, validator: Validators.name),
                      AppTextField(label: context.tr('field.lastName'), controller: _last, required: true, maxLength: 250, validator: Validators.name),
                      GenderField(value: _gender, onChanged: (g) => setState(() => _gender = g)),
                      Row(children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () async {
                              if (await confirm(context, 'CON006')) setState(() => _editing = false);
                            },
                            child: Text(context.tr('common.cancel')),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: LoadingButton(label: context.tr('common.save'), loading: _saving, onPressed: () => _save(p))),
                      ]),
                    ]),
                  )
                : Column(children: [
                    InfoRow(label: context.tr('field.firstName'), value: p.firstName, locked: false),
                    InfoRow(label: context.tr('field.lastName'), value: p.lastName, locked: false),
                    InfoRow(
                      label: context.tr('field.gender'),
                      value: context.tr(switch (p.gender) { 'Male' => 'common.male', 'Female' => 'common.female', _ => 'common.notSelected' }),
                      locked: false,
                    ),
                    // TODO(UC007): email change (OTP purpose EmailChange) for non-social accounts.
                    InfoRow(label: context.tr('field.email'), value: p.email),
                    // TODO(UC007): mobile change -> INF011.
                    InfoRow(label: context.tr('field.mobile'), value: p.mobileE164 ?? '-'),
                    InfoRow(
                      label: context.tr('field.dob'),
                      value: p.dateOfBirth == null ? '-' : DateFormat.yMMMd(lang).format(p.dateOfBirth!),
                      last: true,
                    ),
                  ]),
          ),
          const SizedBox(height: 16),
          SectionCard(
            icon: Icons.accessibility_new,
            title: context.tr('profile.accessibilityNeed'),
            child: ref.watch(_accessibilityNeedsProvider).when(
                  loading: () => const LinearProgressIndicator(),
                  error: (_, __) => Text(context.tr('INF005')),
                  data: (list) => list.isEmpty
                      ? Text(context.tr('profile.notDeclared'), style: const TextStyle(color: AppColors.textSecondary))
                      : Wrap(spacing: 8, runSpacing: 8, children: [for (final t in list) Tag(t.name(lang))]),
                ),
          ),
          const SizedBox(height: 16),
          SectionCard(
            icon: Icons.lock_outline,
            title: context.tr('profile.security'),
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(children: [
              if (!p.isExternalAccount)
                ListTile(
                  leading: const Icon(Icons.password),
                  title: Text(context.tr('changePassword.title')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(Routes.changePassword),
                ),
              if (p.canSelfUnlink)
                ListTile(
                  leading: const Icon(Icons.link_off, color: AppColors.danger),
                  title: Text(context.tr('profile.unlink'), style: const TextStyle(color: AppColors.danger)),
                  onTap: _selfUnlink,
                ),
            ]),
          ),
        ]),
      ),
    );
  }
}
