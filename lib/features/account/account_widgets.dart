import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';

/// Shared building blocks for the Figma "My account | Profile" page
/// (account menu, profile, settings, accessibility, change password).

/// Light grey fill used by the profile detail groups and round header buttons.
const acctFill = Color(0xFFF2F4F6);

/// Chevron / back arrow from the Figma icon set. [forward] points to the
/// reading direction's end (right in LTR, left in RTL).
class AcctArrow extends StatelessWidget {
  const AcctArrow({super.key, this.forward = true, this.size = 24, this.color = AppColors.navy500});
  final bool forward;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    // ic_arrow points left; flip it when it must point right.
    final flip = forward ? !rtl : rtl;
    return Transform.flip(flipX: flip, child: SvgIcon('ic_arrow', size: size, color: color));
  }
}

/// 40px round grey header button (back, QR ...).
class AcctRoundButton extends StatelessWidget {
  const AcctRoundButton({super.key, required this.child, required this.onTap, required this.tooltip});
  final Widget child;
  final VoidCallback onTap;
  final String tooltip;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: Material(
          color: AppColors.navyTint,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(width: tapSize(context), height: tapSize(context), child: Center(child: child)),
          ),
        ),
      );
}

/// Figma "topBar": round back button, centred title, optional trailing button.
/// The back button uses [Navigator.maybePop] so PopScope guards still apply.
class AcctTopBar extends StatelessWidget implements PreferredSizeWidget {
  const AcctTopBar({super.key, required this.title, this.trailing, this.background = AppColors.surface});
  final String title;
  final Widget? trailing;
  final Color background;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) => AppBar(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: false,
        toolbarHeight: 64,
        centerTitle: true,
        leadingWidth: 72,
        leading: Navigator.canPop(context)
            ? Padding(
                padding: const EdgeInsetsDirectional.only(start: 16),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: AcctRoundButton(
                    tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                    onTap: () => Navigator.maybePop(context),
                    child: const AcctArrow(forward: false, size: 20),
                  ),
                ),
              )
            : null,
        title: Text(title, style: AppFonts.heading(16, color: AppColors.navy500)),
        actions: [
          if (trailing != null) Padding(padding: const EdgeInsetsDirectional.only(end: 16), child: trailing),
        ],
      );
}

/// Section heading ("Personal details", "Contact details").
class AcctSectionTitle extends StatelessWidget {
  const AcctSectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsetsDirectional.only(top: 24, bottom: 12),
        child: Row(children: [
          Expanded(child: Text(text, style: AppFonts.heading(18, color: AppColors.navy500))),
          if (trailing != null) trailing!,
        ]),
      );
}

/// Grey rounded group with white hairlines between its rows.
class AcctGroup extends StatelessWidget {
  const AcctGroup({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.s),
        child: ColoredBox(
          color: acctFill,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const Divider(height: 1, thickness: 1, color: AppColors.navyTint),
              children[i],
            ],
          ]),
        ),
      );
}

/// Label-over-value row of a profile group. Editable rows show a pencil,
/// read-only rows a small lock.
class AcctField extends StatelessWidget {
  const AcctField({super.key, required this.label, required this.value, this.onEdit, this.locked = false});
  final String label;
  final String value;
  final VoidCallback? onEdit;
  final bool locked;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 12, 10),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                const SizedBox(height: 4),
                Text(value, style: const TextStyle(fontSize: 16, color: AppColors.navy700)),
              ]),
            ),
            if (onEdit != null)
              IconButton(
                tooltip: context.tr('common.edit'),
                onPressed: onEdit,
                icon: const Icon(Icons.edit_square, size: 22, color: AppColors.navy500),
              )
            else if (locked)
              const Padding(
                padding: EdgeInsetsDirectional.only(end: 8),
                child: Icon(Icons.lock_outline, size: 16, color: AppColors.textHint),
              ),
          ]),
        ),
      );
}

/// Outlined white card with a label and chevron (Figma settings rows).
class AcctOutlinedRow extends StatelessWidget {
  const AcctOutlinedRow({super.key, required this.label, required this.onTap, this.subtitle, this.leading, this.trailing});
  final String label;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Material(
          color: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.s),
            side: const BorderSide(color: AppColors.navy100),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.s),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 12, 10),
                child: Row(children: [
                  if (leading != null) ...[leading!, const SizedBox(width: 12)],
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                      Text(label, style: const TextStyle(fontSize: 16, color: AppColors.navy700)),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(subtitle!, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                      ],
                    ]),
                  ),
                  trailing ?? const AcctArrow(size: 20, color: AppColors.iconSecondary),
                ]),
              ),
            ),
          ),
        ),
      );
}

/// Full-width outlined navy button with an icon and an UPPERCASE label
/// ("LOG OUT", "DELETE ACCOUNT").
class AcctOutlineButton extends StatelessWidget {
  const AcctOutlineButton({super.key, required this.label, required this.icon, required this.onPressed});
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          foregroundColor: AppColors.navy500,
          side: const BorderSide(color: AppColors.navy400),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.s)),
          textStyle: AppFonts.heading(14),
        ),
        icon: Icon(icon, size: 22),
        label: Text(label.toUpperCase()),
        onPressed: onPressed,
      );
}

/// Bottom sheet with the user's ILMI QR code.
Future<void> showAcctQrSheet(BuildContext context, String code) => showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              Expanded(child: Text(ctx.tr('profile.qr'), style: AppFonts.heading(18, color: AppColors.navy500))),
              IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close)),
            ]),
            const SizedBox(height: 8),
            QrImageView(data: code, size: 200),
            SelectableText(code, style: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 3)),
            const SizedBox(height: 8),
            Text(ctx.tr('profile.qrHint'),
                textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          ]),
        ),
      ),
    );
