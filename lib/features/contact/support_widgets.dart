import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';

/// Navy "topBar" used by the Notifications and Contact & Support frames:
/// round back button, actions, large white title and a white sheet with a
/// rounded top ("topShape") that the content scrolls on.
class SupportHeader extends StatelessWidget {
  const SupportHeader({super.key, required this.title, this.subtitle, this.actions = const []});
  final String title;
  final String? subtitle;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return ColoredBox(
      color: AppColors.navy500,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: EdgeInsetsDirectional.fromSTEB(16, MediaQuery.paddingOf(context).top + 8, 16, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              SupportRoundButton(
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                onTap: () => Navigator.maybePop(context),
                // The Figma arrow points left; mirror it for RTL "back".
                child: Transform.flip(flipX: rtl, child: const SvgIcon('ic_arrow', size: 24)),
              ),
              const Spacer(),
              ...actions,
            ]),
            const SizedBox(height: 20),
            Text(title, style: AppFonts.heading(28, color: Colors.white, height: 1.25)),
            if (subtitle != null) ...[
              const SizedBox(height: 4),
              Text(subtitle!, style: const TextStyle(fontSize: 14, color: AppColors.lavender25)),
            ],
            const SizedBox(height: 20),
          ]),
        ),
        // Nudged 1px down so no hairline of navy shows at fractional pixel seams.
        Transform.translate(
          offset: const Offset(0, 1),
          child: Container(
            height: 24,
            decoration: const BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
          ),
        ),
      ]),
    );
  }
}

/// 40px navy400 circle button used in the navy top bar.
class SupportRoundButton extends StatelessWidget {
  const SupportRoundButton({super.key, required this.child, required this.onTap, required this.tooltip});
  final Widget child;
  final VoidCallback onTap;
  final String tooltip;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: Material(
          color: AppColors.navy400,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(width: tapSize(context), height: tapSize(context), child: Center(child: child)),
          ),
        ),
      );
}

/// Underlined uppercase text action on the navy bar (e.g. CLEAR ALL).
class SupportHeaderLink extends StatelessWidget {
  const SupportHeaderLink({super.key, required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.xs),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Text(
            label.toUpperCase(),
            style: AppFonts.heading(12, color: Colors.white).copyWith(
              decoration: TextDecoration.underline,
              decorationColor: Colors.white,
            ),
          ),
        ),
      );
}

/// Figma "bottomSheet": white, rounded top, grabber, header with close.
Future<T?> showSupportSheet<T>(
  BuildContext context, {
  required String title,
  required Widget Function(BuildContext ctx) body,
  List<Widget> Function(BuildContext ctx)? footer,
}) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.85),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(color: AppColors.iconDisabled, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 16),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: Text(title, style: AppFonts.heading(20, height: 1.3))),
                const SizedBox(width: 8),
                Material(
                  color: AppColors.navyTint,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => Navigator.pop(ctx),
                    child: const SizedBox(
                        width: 32, height: 32, child: Icon(Icons.close, size: 18, color: AppColors.navy500)),
                  ),
                ),
              ]),
              const SizedBox(height: 16),
              Flexible(child: SingleChildScrollView(child: body(ctx))),
              if (footer != null) ...[
                const SizedBox(height: 24),
                for (final (i, w) in footer(ctx).indexed) ...[if (i > 0) const SizedBox(height: 8), w],
              ],
            ]),
          ),
        ),
      ),
    );

/// Full-width uppercase sheet button (filled seablue, navy, or outlined).
class SupportSheetButton extends StatelessWidget {
  const SupportSheetButton(
      {super.key, required this.label, required this.onPressed, this.outlined = false, this.dark = false});
  final String label;
  final VoidCallback onPressed;
  final bool outlined;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final text = Text(label.toUpperCase());
    if (outlined) {
      return OutlinedButton(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          foregroundColor: AppColors.navy500,
          side: const BorderSide(color: AppColors.navy500),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.s)),
          textStyle: AppFonts.heading(14),
        ),
        onPressed: onPressed,
        child: text,
      );
    }
    return FilledButton(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        backgroundColor: dark ? AppColors.navy700 : null,
        foregroundColor: dark ? Colors.white : null,
        textStyle: AppFonts.heading(14),
      ),
      onPressed: onPressed,
      child: text,
    );
  }
}
