import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../data/models/family_models.dart';
import '../../data/models/user_models.dart';
import 'family_screen.dart';
import 'family_widgets.dart';

/// UC017 dependent profile + UC016 unlink dependent.
/// Styled after the Figma family frames (top bar, round avatar, bordered
/// cards, unlink confirmation sheet 9217:63182).
class DependentProfileScreen extends ConsumerWidget {
  const DependentProfileScreen({super.key, required this.id});
  final String id;

  Future<void> _unlink(BuildContext context, WidgetRef ref, Dependent d) async {
    if (!await unlinkDependent(context, ref, d)) return;
    ref.invalidate(dependentsProvider);
    if (context.mounted) context.pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = context.lang;
    final value = ref.watch(dependentsProvider);
    final dependent = value.valueOrNull?.where((x) => x.userId == id).firstOrNull;
    return Scaffold(
      backgroundColor: FamilyStyle.background,
      appBar: FamilyTopBar(title: context.tr('family.profile')),
      body: AsyncView<List<Dependent>>(
        value: value,
        onRetry: () => ref.invalidate(dependentsProvider),
        data: (list) {
          final d = list.where((x) => x.userId == id).firstOrNull;
          if (d == null) return EmptyState(message: context.tr('ERR015'));
          final active = d.accountStatus == AccountStatus.active;
          final types = {for (final t in ref.watch(_typesProvider).valueOrNull ?? const <DisabilityType>[]) t.id: t};
          return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
            Center(
              child: Column(children: [
                FamilyAvatar(avatarId: d.avatarId, size: 88),
                const SizedBox(height: 12),
                Text(d.fullName, textAlign: TextAlign.center, style: AppFonts.heading(20, color: AppColors.navy500, height: 1.2)),
                const SizedBox(height: 8),
                Tag(
                  context.tr(active ? 'family.linkedActive' : 'family.pending'),
                  color: active ? AppColors.successLight : AppColors.warningLight,
                  textColor: active ? AppColors.success : AppColors.warning,
                ),
              ]),
            ),
            const SizedBox(height: 24),
            _Card(
              title: context.tr('family.info'),
              child: Column(children: [
                InfoRow(label: context.tr('field.email'), value: d.email.isEmpty ? '-' : d.email),
                InfoRow(label: context.tr('field.dob'), value: d.dateOfBirth == null ? '-' : DateFormat.yMMMd(lang).format(d.dateOfBirth!)),
                InfoRow(
                  label: context.tr('field.gender'),
                  value: context.tr(switch (d.gender) { 'Male' => 'common.male', 'Female' => 'common.female', _ => 'common.notSelected' }),
                ),
                InfoRow(
                  label: context.tr('profile.accessibilityNeed'),
                  value: d.disabilityTypeIds.isEmpty
                      ? context.tr('profile.notDeclared')
                      : d.disabilityTypeIds.map((i) => types[i]?.name(lang) ?? '#$i').join(', '),
                  last: true,
                ),
              ]),
            ),
            const SizedBox(height: 16),
            // The backend never returns a dependent's QR code (BR04).
            if (d.qrCode.isNotEmpty) _Card(
              title: context.tr('family.qr'),
              child: Center(
                child: Column(children: [
                  QrImageView(data: d.qrCode, size: 160, eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: AppColors.navy700),
                      dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: AppColors.navy700)),
                  const SizedBox(height: 8),
                  SelectableText(d.qrCode, style: AppFonts.heading(16, color: AppColors.navy500).copyWith(letterSpacing: 3)),
                ]),
              ),
            ),
            const SizedBox(height: 16),
            _Card(
              title: context.tr('family.achievements'),
              // TODO: achievements & progress (out of Phase 1 backend scope).
              child: Text(context.tr('common.comingSoon'), style: FamilyStyle.body16.copyWith(fontSize: 14)),
            ),
          ]);
        },
      ),
      bottomNavigationBar: dependent == null
          ? null
          : FamilyBottomBar(color: FamilyStyle.background, children: [
              FamilyButton(
                label: context.tr('family.unlinkBtn'),
                outlined: true,
                leading: SvgPicture.asset('$figmaAsset/family_unlink.svg', width: 20, height: 20),
                onPressed: () => _unlink(context, ref, dependent),
              ),
            ]),
    );
  }
}

/// White bordered card (Figma listItem surface) with a 16px bold title.
class _Card extends StatelessWidget {
  const _Card({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppRadius.s),
          border: Border.all(color: FamilyStyle.border),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(title, style: FamilyStyle.title16),
          const SizedBox(height: 8),
          child,
        ]),
      );
}

final _typesProvider = FutureProvider.autoDispose<List<DisabilityType>>(
    (ref) => ref.watch(lookupRepositoryProvider).disabilityTypes());
