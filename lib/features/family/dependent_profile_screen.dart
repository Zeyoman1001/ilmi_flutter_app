import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/providers.dart';
import '../../core/state/auth_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../data/models/family_models.dart';
import '../../data/models/user_models.dart';
import 'family_screen.dart';

/// UC017 dependent profile + UC016 unlink dependent.
class DependentProfileScreen extends ConsumerWidget {
  const DependentProfileScreen({super.key, required this.id});
  final String id;

  Future<void> _unlink(BuildContext context, WidgetRef ref, Dependent d) async {
    if (!await confirm(context, 'CON005',
        title: context.tr('family.unlinkTitle', {'name': d.firstName}), destructive: true, icon: Icons.link_off)) {
      return;
    }
    try {
      await ref.read(familyRepositoryProvider).unlink(d.userId);
      await ref.read(authControllerProvider.notifier).refreshProfile(); // may drop Parent rule
      ref.invalidate(dependentsProvider);
      if (context.mounted) context.pop();
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = context.lang;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('family.profile'))),
      body: AsyncView<List<Dependent>>(
        value: ref.watch(dependentsProvider),
        onRetry: () => ref.invalidate(dependentsProvider),
        data: (list) {
          final d = list.where((x) => x.userId == id).firstOrNull;
          if (d == null) return EmptyState(message: context.tr('ERR015'));
          final active = d.accountStatus == AccountStatus.active;
          final types = {for (final t in ref.watch(_typesProvider).valueOrNull ?? const <DisabilityType>[]) t.id: t};
          return ListView(padding: const EdgeInsets.all(20), children: [
            Center(
              child: Column(children: [
                AvatarView(avatarId: d.avatarId, size: 88),
                const SizedBox(height: 10),
                Text(d.fullName, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Tag(
                  context.tr(active ? 'family.linkedActive' : 'family.pending'),
                  color: active ? AppColors.successLight : AppColors.warningLight,
                  textColor: active ? AppColors.success : AppColors.warning,
                ),
              ]),
            ),
            const SizedBox(height: 20),
            SectionCard(
              icon: Icons.badge_outlined,
              title: context.tr('family.info'),
              child: Column(children: [
                InfoRow(label: context.tr('field.email'), value: d.email),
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
            SectionCard(
              icon: Icons.qr_code_2,
              title: context.tr('family.qr'),
              child: Column(children: [
                QrImageView(data: d.qrCode, size: 160),
                SelectableText(d.qrCode, style: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 3)),
              ]),
            ),
            const SizedBox(height: 16),
            SectionCard(
              icon: Icons.emoji_events_outlined,
              title: context.tr('family.achievements'),
              // TODO: achievements & progress (out of Phase 1 backend scope).
              child: Text(context.tr('common.comingSoon'), style: const TextStyle(color: AppColors.textSecondary)),
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger, side: const BorderSide(color: AppColors.danger)),
              icon: const Icon(Icons.link_off),
              label: Text(context.tr('family.unlinkBtn')),
              onPressed: () => _unlink(context, ref, d),
            ),
          ]);
        },
      ),
    );
  }
}

final _typesProvider = FutureProvider.autoDispose<List<DisabilityType>>(
    (ref) => ref.watch(lookupRepositoryProvider).disabilityTypes());
