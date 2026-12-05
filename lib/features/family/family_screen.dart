import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/providers.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../data/models/family_models.dart';
import '../../data/models/user_models.dart';

final dependentsProvider = FutureProvider.autoDispose<List<Dependent>>(
    (ref) => ref.watch(familyRepositoryProvider).dependents());

/// UC017 View family (adults only - enforced by the router).
class FamilyScreen extends ConsumerWidget {
  const FamilyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(dependentsProvider);
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 76,
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(context.tr('family.title'), style: const TextStyle(fontWeight: FontWeight.w800)),
          Text(context.tr('family.subtitle'), style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
        ]),
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.refresh(dependentsProvider.future),
        child: ListView(padding: const EdgeInsets.all(20), children: [
          Row(children: [
            Expanded(
              child: FilledButton.icon(
                icon: const Icon(Icons.person_add_alt),
                label: Text(context.tr('family.add')),
                onPressed: () => context.push(Routes.addDependent).then((_) => ref.invalidate(dependentsProvider)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.qr_code_scanner),
                label: Text(context.tr('family.link')),
                onPressed: () => context.push(Routes.linkDependent).then((_) => ref.invalidate(dependentsProvider)),
              ),
            ),
          ]),
          const SizedBox(height: 24),
          Text(context.tr('family.linked'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          AsyncView<List<Dependent>>(
            value: value,
            onRetry: () => ref.invalidate(dependentsProvider),
            data: (list) => list.isEmpty
                ? EmptyState(message: context.tr('ERR015'), icon: Icons.family_restroom)
                : Column(children: [for (final d in list) DependentTile(dependent: d)]),
          ),
        ]),
      ),
    );
  }
}

class DependentTile extends ConsumerWidget {
  const DependentTile({super.key, required this.dependent});
  final Dependent dependent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = dependent;
    final active = d.accountStatus == AccountStatus.active;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: AvatarView(avatarId: d.avatarId, size: 48),
        title: Text(d.fullName, style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Wrap(spacing: 6, runSpacing: 4, children: [
            if (d.age != null) Tag('${d.age} ${context.tr('common.years')}', color: AppColors.background, textColor: AppColors.textSecondary),
            Tag(
              context.tr(active ? 'family.active' : 'family.pending'),
              color: active ? AppColors.successLight : AppColors.warningLight,
              textColor: active ? AppColors.success : AppColors.warning,
            ),
          ]),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.push(Routes.dependent(d.userId)).then((_) => ref.invalidate(dependentsProvider)),
      ),
    );
  }
}
