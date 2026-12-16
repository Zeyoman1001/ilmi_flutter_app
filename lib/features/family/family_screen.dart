import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/providers.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../data/models/family_models.dart';
import '../../data/models/user_models.dart';
import 'family_widgets.dart';

final dependentsProvider = FutureProvider.autoDispose<List<Dependent>>(
    (ref) => ref.watch(familyRepositoryProvider).dependents());

/// UC017 View family (adults only - enforced by the router).
/// Figma: "My account / Family / Parents" - empty state (9217:61664),
/// completed state (9217:61711), "Add child" sheet (9217:61443).
class FamilyScreen extends ConsumerWidget {
  const FamilyScreen({super.key});

  Future<void> _addDependent(BuildContext context, WidgetRef ref) =>
      context.push(Routes.addDependent).then((_) => ref.invalidate(dependentsProvider));

  Future<void> _linkDependent(BuildContext context, WidgetRef ref) =>
      context.push(Routes.linkDependent).then((_) => ref.invalidate(dependentsProvider));

  Future<void> _showAddChild(BuildContext context, WidgetRef ref) async {
    final choice = await showFamilySheet<int>(context, builder: (ctx) => const _AddChildSheet());
    if (!context.mounted || choice == null) return;
    choice == 0 ? await _linkDependent(context, ref) : await _addDependent(context, ref);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(dependentsProvider);
    final list = value.valueOrNull;
    final empty = list != null && list.isEmpty;
    final bg = empty ? Colors.white : FamilyStyle.background;

    return Scaffold(
      backgroundColor: bg,
      appBar: FamilyTopBar(title: context.tr('family.title'), color: bg),
      body: AsyncView<List<Dependent>>(
        value: value,
        onRetry: () => ref.invalidate(dependentsProvider),
        data: (list) => list.isEmpty
            ? const _EmptyFamily()
            : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 20, 16, 8),
                  child: Text(context.tr('familyx.myFamily'),
                      style: AppFonts.heading(20, color: const Color(0xFF0B172B), height: 1.2)),
                ),
                SvgPicture.asset('$figmaAsset/family_bottom_shape.svg', height: 28.41, fit: BoxFit.fill),
                Expanded(
                  child: ColoredBox(
                    color: Colors.white,
                    child: RefreshIndicator(
                      onRefresh: () async => ref.refresh(dependentsProvider.future),
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        itemCount: list.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 16),
                        itemBuilder: (_, i) => DependentTile(dependent: list[i]),
                      ),
                    ),
                  ),
                ),
              ]),
      ),
      bottomNavigationBar: list == null
          ? null
          : empty
              ? FamilyBottomBar(children: [
                  FamilyButton(label: context.tr('familyx.createProfile'), outlined: true, onPressed: () => _addDependent(context, ref)),
                  FamilyButton(label: context.tr('familyx.scanProfile'), onPressed: () => _linkDependent(context, ref)),
                ])
              : FamilyBottomBar(children: [
                  FamilyButton(
                    label: context.tr('familyx.addChild'),
                    leading: SvgPicture.asset('$figmaAsset/family_plus.svg', width: 24, height: 24),
                    onPressed: () => _showAddChild(context, ref),
                  ),
                ]),
    );
  }
}

/// Empty state: "Add your child" illustration + copy.
class _EmptyFamily extends StatelessWidget {
  const _EmptyFamily();

  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const _AddChildIllustration(),
            const SizedBox(height: 24),
            Text(context.tr('familyx.emptyTitle'),
                textAlign: TextAlign.center, style: AppFonts.heading(24, color: AppColors.navy500, height: 28 / 24)),
            const SizedBox(height: 12),
            Text(context.tr('familyx.emptyBody'),
                textAlign: TextAlign.center, style: FamilyStyle.body16.copyWith(color: AppColors.textSecondary)),
          ]),
        ),
      );
}

/// Figma group 9217:61670 (343 x 133): grey disc with a lavender person, a lime
/// "+" badge and four lavender rays.
class _AddChildIllustration extends StatelessWidget {
  const _AddChildIllustration();

  static Widget _ray(String name, double l, double t, double w, double h, double sw, double sh) => Positioned(
        left: l,
        top: t,
        width: w,
        height: h,
        child: Center(
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.rotationZ(-7.2 * math.pi / 180)..scaleByDouble(-1.0, 1.0, 1.0, 1.0),
            child: SvgPicture.asset('$figmaAsset/$name.svg', width: sw, height: sh),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 343,
        height: 133,
        child: Stack(clipBehavior: Clip.none, children: [
          Positioned(
            left: 120,
            top: 31.06,
            child: Container(
              width: 102,
              height: 102,
              decoration: const BoxDecoration(color: AppColors.navyTint, shape: BoxShape.circle),
              padding: const EdgeInsets.only(left: 27.16, top: 24.3),
              alignment: Alignment.topLeft,
              child: SvgPicture.asset('$figmaAsset/family_empty_person.svg', width: 47.91, height: 54.14),
            ),
          ),
          Positioned(
            left: 183.68,
            top: 33.93,
            child: SvgPicture.asset('$figmaAsset/family_empty_plus.svg', width: 29.29, height: 29.29),
          ),
          _ray('family_ray1', 112.1, 0.5, 17.2, 32.7, 13.4, 31.31),
          _ray('family_ray2', 89.0, 24.4, 18.8, 18.6, 16.86, 16.57),
          _ray('family_ray3', 86.8, 56.8, 25.6, 9.7, 24.9, 6.68),
          _ray('family_ray4', 95.4, 78.0, 10.7, 6.4, 10.11, 5.15),
        ]),
      );
}

/// "ADD CHILD" sheet. Pops 0 = scan/link an existing profile, 1 = create.
/// ("Invite via link" from the design has no backend support - not shown.)
class _AddChildSheet extends StatelessWidget {
  const _AddChildSheet();

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(24, 0, 24, 16),
          child: Row(children: [
            Expanded(
              child: Text(context.tr('familyx.addChild').toUpperCase(),
                  style: AppFonts.heading(16, color: AppColors.navy500, height: 1.5)),
            ),
            Material(
              color: FamilyStyle.secondaryAction,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => Navigator.pop(context),
                child: SizedBox(
                  width: tapSize(context),
                  height: tapSize(context),
                  child: Center(child: SvgPicture.asset('$figmaAsset/family_close.svg', width: 20, height: 20)),
                ),
              ),
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          child: Column(children: [
            _SheetOption(
              icon: Container(
                width: 34,
                height: 34,
                decoration: const BoxDecoration(color: FamilyStyle.seablue25, shape: BoxShape.circle),
                child: const Icon(Icons.qr_code_scanner, size: 18, color: AppColors.navy400),
              ),
              title: context.tr('familyx.optScan'),
              subtitle: context.tr('familyx.optScanSub'),
              onTap: () => Navigator.pop(context, 0),
            ),
            _SheetOption(
              icon: SvgPicture.asset('$figmaAsset/family_ic_create_profile.svg', width: 34, height: 34),
              title: context.tr('familyx.optCreate'),
              subtitle: context.tr('familyx.optCreateSub'),
              onTap: () => Navigator.pop(context, 1),
            ),
          ]),
        ),
      ]);
}

class _SheetOption extends StatelessWidget {
  const _SheetOption({required this.icon, required this.title, required this.subtitle, required this.onTap});
  final Widget icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: FamilyStyle.divider))),
          child: Row(children: [
            icon,
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: const TextStyle(fontSize: 16, height: 1.5, color: AppColors.textPrimary)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: FamilyStyle.caption12.copyWith(color: AppColors.textSecondary)),
                ]),
              ),
            ),
          ]),
        ),
      );
}

/// Figma "listItem": round avatar, name, details line and an unlink button.
class DependentTile extends ConsumerWidget {
  const DependentTile({super.key, required this.dependent});
  final Dependent dependent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = dependent;
    final active = d.accountStatus == AccountStatus.active;
    final details = [
      if (d.age != null) context.tr('common.years', {'n': '${d.age}'}),
      if (!active) context.tr('family.pending'),
    ].join(' · ');
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.s),
        side: const BorderSide(color: FamilyStyle.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(Routes.dependent(d.userId)).then((_) => ref.invalidate(dependentsProvider)),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 12, 12),
          child: Row(children: [
            FamilyAvatar(avatarId: d.avatarId),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(d.fullName, maxLines: 1, overflow: TextOverflow.ellipsis, style: FamilyStyle.title16),
                  if (details.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(details,
                        style: FamilyStyle.caption12.copyWith(color: active ? FamilyStyle.textSecondary : AppColors.warning)),
                  ],
                ]),
              ),
            ),
            const SizedBox(width: 12),
            Tooltip(
              message: context.tr('family.unlinkBtn'),
              child: Material(
                color: FamilyStyle.seablue25,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () async {
                    if (await unlinkDependent(context, ref, d)) ref.invalidate(dependentsProvider);
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(7),
                    child: SvgPicture.asset('$figmaAsset/family_unlink.svg', width: 20, height: 20),
                  ),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
