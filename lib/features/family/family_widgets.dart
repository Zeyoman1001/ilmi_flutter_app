import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/providers.dart';
import '../../core/state/auth_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../data/models/family_models.dart';

/// Shared building blocks for the Figma "My account / Family / Parents" frames.
class FamilyStyle {
  FamilyStyle._();
  static const background = Color(0xFFF3F5F6); // surface/surfacebackground
  static const secondaryAction = Color(0x14022B4B); // surface/surfaceactionsecondarydefault
  static const border = Color(0xFFBAC6CF); // border/bordersecondarydefault
  static const borderAction = Color(0xFF819CB1); // border/borderactiondefault
  static const divider = Color(0xFFDADDE3);
  static const textSecondary = Color(0xFF42596B);
  static const seablue25 = Color(0xFFECFAFE);
  static const barrier = Color(0x8F07172D);

  static const body16 = TextStyle(fontSize: 16, height: 1.5, color: textSecondary);
  static const title16 = TextStyle(fontSize: 16, height: 1.5, fontWeight: FontWeight.w700, color: AppColors.navy500);
  static const caption12 = TextStyle(fontSize: 12, height: 4 / 3, color: textSecondary);
}

bool _isRtl(BuildContext context) => Directionality.of(context) == TextDirection.rtl;

/// Round 40px back button (icon/essential/ArrowLeft, mirrored in RTL).
class FamilyBackButton extends StatelessWidget {
  const FamilyBackButton({super.key, this.onPressed});
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Material(
        color: FamilyStyle.secondaryAction,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed ?? () => Navigator.maybePop(context),
          child: SizedBox(
            width: tapSize(context),
            height: tapSize(context),
            child: Center(
              child: Transform.flip(
                flipX: _isRtl(context),
                child: SvgPicture.asset('$figmaAsset/family_arrow_left.svg', width: 20, height: 20),
              ),
            ),
          ),
        ),
      );
}

/// Figma "topBar / topNavigation": back button + centred UPPERCASE title.
class FamilyTopBar extends StatelessWidget implements PreferredSizeWidget {
  const FamilyTopBar({super.key, required this.title, this.onBack, this.color = FamilyStyle.background});
  final String title;
  final VoidCallback? onBack;
  final Color color;

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context) => Material(
        color: color,
        child: SafeArea(
          bottom: false,
          child: SizedBox(
            height: 56,
            child: Stack(alignment: Alignment.center, children: [
              PositionedDirectional(start: 16, top: 8, child: FamilyBackButton(onPressed: onBack)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 64),
                child: Text(
                  title.toUpperCase(),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.heading(14, color: AppColors.navy500, height: 20 / 14),
                ),
              ),
            ]),
          ),
        ),
      );
}

/// Lavender segmented progress bar (ProgressBar component).
class FamilyProgress extends StatelessWidget {
  const FamilyProgress({super.key, required this.step, required this.total});
  final int step;
  final int total;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        child: Row(children: [
          for (var i = 0; i < total; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            Expanded(
              child: Container(
                height: 6,
                decoration: BoxDecoration(
                  color: i < step ? AppColors.lavender400 : FamilyStyle.secondaryAction,
                  borderRadius: BorderRadius.circular(200),
                ),
              ),
            ),
          ],
        ]),
      );
}

/// Centred 24px heading + 16px subtitle ("Question Container").
class FamilyHeading extends StatelessWidget {
  const FamilyHeading({super.key, required this.title, this.subtitle});
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => Column(children: [
        Text(title, textAlign: TextAlign.center, style: AppFonts.heading(24, color: AppColors.navy500, height: 28 / 24)),
        if (subtitle != null) ...[
          const SizedBox(height: 12),
          Text(subtitle!, textAlign: TextAlign.center, style: FamilyStyle.body16),
        ],
      ]);
}

/// Full-width 56px buttons with UPPERCASE labels.
class FamilyButton extends StatelessWidget {
  const FamilyButton({super.key, required this.label, required this.onPressed, this.outlined = false, this.loading = false, this.leading});
  final String label;
  final VoidCallback? onPressed;
  final bool outlined;
  final bool loading;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final text = Text(label.toUpperCase(), overflow: TextOverflow.ellipsis, style: AppFonts.heading(14, color: AppColors.navy500, height: 20 / 14));
    final child = loading
        ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.navy700))
        : Row(mainAxisSize: MainAxisSize.min, children: [
            if (leading != null) ...[leading!, const SizedBox(width: 8)],
            Flexible(child: text),
          ]);
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.s));
    const size = Size.fromHeight(56);
    if (outlined) {
      return OutlinedButton(
        style: OutlinedButton.styleFrom(
          minimumSize: size,
          shape: shape,
          foregroundColor: AppColors.navy500,
          side: const BorderSide(color: FamilyStyle.borderAction),
        ),
        onPressed: loading ? null : onPressed,
        child: child,
      );
    }
    return FilledButton(
      style: FilledButton.styleFrom(
        minimumSize: size,
        shape: shape,
        backgroundColor: AppColors.seablue300,
        foregroundColor: AppColors.navy500,
        disabledBackgroundColor: FamilyStyle.background,
      ),
      onPressed: loading ? null : onPressed,
      child: child,
    );
  }
}

/// Pinned bottom area of the Figma "bottomBar / bottomNav" (16px sides, 8px gaps).
class FamilyBottomBar extends StatelessWidget {
  const FamilyBottomBar({super.key, required this.children, this.color = Colors.white});
  final List<Widget> children;
  final Color color;

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: color,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (var i = 0; i < children.length; i++) ...[if (i > 0) const SizedBox(height: 8), children[i]],
            ]),
          ),
        ),
      );
}

/// Circular avatar (the Figma thumbnails are round).
class FamilyAvatar extends StatelessWidget {
  const FamilyAvatar({super.key, this.avatarId, this.size = 40});
  final int? avatarId;
  final double size;

  @override
  Widget build(BuildContext context) => ClipOval(child: AvatarView(avatarId: avatarId, size: size));
}

/// Floating bottom sheet: slanted "topShape" + white body, 8px side margins.
Future<T?> showFamilySheet<T>(BuildContext context, {required WidgetBuilder builder}) => showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: FamilyStyle.barrier,
      elevation: 0,
      builder: (ctx) {
        final bottom = math.max(MediaQuery.viewPaddingOf(ctx).bottom, 8.0);
        return Padding(
          padding: EdgeInsets.fromLTRB(8, 8, 8, bottom),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SvgPicture.asset('$figmaAsset/family_sheet_top.svg', height: 23.57, fit: BoxFit.fill),
            Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(AppRadius.m)),
              ),
              child: builder(ctx),
            ),
          ]),
        );
      },
    );

/// "illustrationQuestion": seablue disc with a "?" and a navy burst.
class FamilyQuestionIllustration extends StatelessWidget {
  const FamilyQuestionIllustration({super.key});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 112,
        height: 112,
        child: Stack(clipBehavior: Clip.none, children: [
          Positioned(
            left: 71,
            top: 0,
            width: 45.5,
            height: 70.1,
            child: Center(
              child: Transform.rotate(
                angle: 7.2 * math.pi / 180,
                child: SvgPicture.asset('$figmaAsset/family_q_pattern.svg', width: 37.85, height: 65.85),
              ),
            ),
          ),
          Positioned(
            left: 32,
            top: 36,
            child: Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(color: AppColors.seablue400, shape: BoxShape.circle),
              padding: const EdgeInsetsDirectional.only(start: 12, top: 7),
              alignment: AlignmentDirectional.topStart,
              child: SvgPicture.asset('$figmaAsset/family_q_mark.svg', width: 23, height: 34.39),
            ),
          ),
        ]),
      );
}

/// Confirmation sheet with the question illustration, title, body and
/// CANCEL / confirm buttons side by side. Returns true when confirmed.
Future<bool> showFamilyConfirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
}) async {
  final ok = await showFamilySheet<bool>(
    context,
    builder: (ctx) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SizedBox(
        height: 96,
        child: OverflowBox(
          alignment: Alignment.topCenter,
          maxHeight: 112,
          child: Transform.translate(offset: const Offset(0, -8), child: const FamilyQuestionIllustration()),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
        child: Column(children: [
          Text(title, textAlign: TextAlign.center, style: AppFonts.heading(20, height: 1.2)),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, height: 20 / 14, color: FamilyStyle.textSecondary)),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        child: Row(children: [
          Expanded(child: FamilyButton(label: ctx.tr('common.cancel'), outlined: true, onPressed: () => Navigator.pop(ctx, false))),
          const SizedBox(width: 8),
          Expanded(child: FamilyButton(label: confirmLabel, onPressed: () => Navigator.pop(ctx, true))),
        ]),
      ),
    ]),
  );
  return ok ?? false;
}

/// UC016 unlink: CON005 confirmation, repository call, profile refresh (may
/// drop the Parent rule). Returns true when the dependent was unlinked.
Future<bool> unlinkDependent(BuildContext context, WidgetRef ref, Dependent d) async {
  final confirmed = await showFamilyConfirm(
    context,
    title: context.tr('family.unlinkTitle', {'name': d.firstName}),
    message: context.tr('CON005'),
    confirmLabel: context.tr('familyx.unlink'),
  );
  if (!confirmed) return false;
  try {
    await ref.read(familyRepositoryProvider).unlink(d.userId);
    await ref.read(authControllerProvider.notifier).refreshProfile();
    return true;
  } catch (e) {
    if (context.mounted) showError(context, e);
    return false;
  }
}
