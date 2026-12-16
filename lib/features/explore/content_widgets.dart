import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';

/// Shared building blocks for the Figma "Explore" and "ilmi updates" screens
/// (same patterns as the home screen: category dot, NEW-style tags, angled
/// sheet edges, uppercase small buttons).

/// 24px ExtraBold section title ("Trending", "Clusters spaces", ...).
class ContentSectionTitle extends StatelessWidget {
  const ContentSectionTitle(this.text, {super.key, this.padding = const EdgeInsets.fromLTRB(16, 24, 16, 16), this.trailing});
  final String text;
  final EdgeInsetsGeometry padding;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: padding,
        child: Row(children: [
          Expanded(child: Text(text, style: AppFonts.heading(24, height: 1.33))),
          if (trailing != null) trailing!,
        ]),
      );
}

/// Seablue dot + category text, optionally followed by a tag.
class CategoryLine extends StatelessWidget {
  const CategoryLine({super.key, required this.text, this.tag, this.dotColor = AppColors.seablue400});
  final String text;
  final String? tag;
  final Color dotColor;

  @override
  Widget build(BuildContext context) => Row(children: [
        Container(width: 6, height: 6, decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Flexible(
          child: Text(text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.navy500)),
        ),
        if (tag != null) ...[const SizedBox(width: 8), ContentTag(tag!)],
      ]);
}

/// Small uppercase tag ("NEW" in the design).
class ContentTag extends StatelessWidget {
  const ContentTag(this.text, {super.key, this.background = AppColors.navyTint, this.radius = AppRadius.xxs});
  final String text;
  final Color background;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
        height: 20,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(radius)),
        child: Text(text.toUpperCase(), style: AppFonts.heading(10, color: AppColors.navy500)),
      );
}

/// 40px round icon button; used over hero images and in headers.
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({
    super.key,
    required this.tooltip,
    required this.onTap,
    this.icon,
    this.child,
    this.background = AppColors.surface,
    this.foreground = AppColors.navy500,
    this.showDot = false,
  });
  final String tooltip;
  final VoidCallback onTap;
  final IconData? icon;
  final Widget? child;
  final Color background;
  final Color foreground;
  final bool showDot;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: Badge(
          isLabelVisible: showDot,
          smallSize: 8,
          backgroundColor: AppColors.seablue400,
          child: Material(
            color: background,
            shape: const CircleBorder(),
            elevation: 0,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: SizedBox(
                width: tapSize(context),
                height: tapSize(context),
                child: Center(child: child ?? Icon(icon, size: 20, color: foreground)),
              ),
            ),
          ),
        ),
      );
}

/// Back button drawn with the Figma chevron (points left = LTR back; mirrored in RTL).
class ContentBackButton extends StatelessWidget {
  const ContentBackButton({super.key, this.background = AppColors.surface, this.foreground = AppColors.navy500});
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return RoundIconButton(
      tooltip: context.tr('common.back'),
      background: background,
      onTap: () => Navigator.maybePop(context),
      child: Transform.flip(flipX: rtl, child: SvgIcon('ic_arrow', size: 24, color: foreground)),
    );
  }
}

/// Uppercase small button (BOOK / SEE MORE style).
class ContentSmallButton extends StatelessWidget {
  const ContentSmallButton({
    super.key,
    required this.label,
    required this.onTap,
    this.background = AppColors.seablue300,
    this.foreground = AppColors.navy700,
    this.height = 40,
  });
  final String label;
  final VoidCallback onTap;
  final Color background;
  final Color foreground;
  final double height;

  @override
  Widget build(BuildContext context) => Material(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.s),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.s),
          onTap: onTap,
          child: Container(
            height: height,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.center,
            child: Text(label.toUpperCase(),
                maxLines: 1, style: AppFonts.heading(12, color: foreground).copyWith(letterSpacing: 0.3)),
          ),
        ),
      );
}

/// The slightly skewed 29px "topShape" edge that joins two sections
/// (gray header -> white sheet). [color] is the colour of the lower section.
class AngledEdge extends StatelessWidget {
  const AngledEdge({super.key, required this.color, this.background = Colors.transparent, this.height = 29, this.flip = false});
  final Color color;
  final Color background;
  final double height;

  /// Draws the edge upside down (bottom edge of a section).
  final bool flip;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(
          painter: _AngledEdgePainter(
            color: color,
            background: background,
            flip: flip,
            rtl: Directionality.of(context) == TextDirection.rtl,
          ),
        ),
      );
}

class _AngledEdgePainter extends CustomPainter {
  _AngledEdgePainter({required this.color, required this.background, required this.flip, required this.rtl});
  final Color color;
  final Color background;
  final bool flip;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    if (background.a > 0) canvas.drawRect(Offset.zero & size, Paint()..color = background);
    canvas.save();
    if (flip) {
      canvas.translate(0, size.height);
      canvas.scale(1, -1);
    }
    if (rtl) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    final w = size.width;
    final h = size.height;
    const r = 16.0;
    // Low start (left), high end (right), rounded top corners.
    final path = Path()
      ..moveTo(0, h + 1)
      ..lineTo(0, h * 0.45 + r * 0.6)
      ..quadraticBezierTo(0, h * 0.45, r, h * 0.42)
      ..lineTo(w - r, 0.5)
      ..quadraticBezierTo(w, 0, w, r * 0.8)
      ..lineTo(w, h + 1)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_AngledEdgePainter old) =>
      old.color != color || old.background != background || old.flip != flip || old.rtl != rtl;
}

/// Thin divider used between list tiles in the Figma lists.
class ContentDivider extends StatelessWidget {
  const ContentDivider({super.key, this.height = 41});
  final double height;

  @override
  Widget build(BuildContext context) => Divider(height: height, thickness: 1, color: AppColors.iconDisabled.withValues(alpha: 0.4));
}

/// Hero image (372px in "Exhibits details") with a white sheet overlapping it
/// via the angled edge, and floating back / action buttons.
class ContentDetailScaffold extends StatelessWidget {
  const ContentDetailScaffold({
    super.key,
    required this.hero,
    required this.children,
    this.actions = const [],
    this.bottom,
  });
  final Widget hero;
  final List<Widget> children;
  final List<Widget> actions;
  final Widget? bottom;

  static const heroHeight = 372.0;

  /// Translucent dark circle used for buttons over the hero image.
  static final heroButtonColor = Colors.black.withValues(alpha: 0.3);
  static const overlap = 37.0;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Stack(children: [
        CustomScrollView(slivers: [
          SliverToBoxAdapter(
            child: SizedBox(
              height: heroHeight,
              child: Stack(fit: StackFit.expand, children: [
                hero,
                const Positioned(left: 0, right: 0, bottom: 0, child: AngledEdge(color: AppColors.surface)),
              ]),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            sliver: SliverList.list(children: children),
          ),
        ]),
        PositionedDirectional(
          top: top + 8,
          start: 16,
          end: 16,
          child: Row(children: [
            ContentBackButton(background: heroButtonColor, foreground: Colors.white),
            const Spacer(),
            for (final a in actions) ...[const SizedBox(width: 8), a],
          ]),
        ),
      ]),
      bottomNavigationBar: bottom,
    );
  }
}

/// Icon + label + value column ("date time price" row in "Exhibits details").
class InfoColumn extends StatelessWidget {
  const InfoColumn({super.key, required this.icon, required this.label, required this.value});
  final Widget icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(children: [
        SizedBox(width: 28, height: 28, child: Center(child: icon)),
        const SizedBox(height: 12),
        // Figma event details: bold value ("16 Dec") with a small line under it ("2026").
        Text(value, textAlign: TextAlign.center, style: AppFonts.heading(16, color: AppColors.navy500, height: 1.3)),
        const SizedBox(height: 2),
        Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
      ]);
}

/// Collapsible "Dropdown" row from "Exhibits details".
class ContentExpandable extends StatefulWidget {
  const ContentExpandable({super.key, required this.title, required this.child, this.initiallyExpanded = false});
  final String title;
  final Widget child;
  final bool initiallyExpanded;

  @override
  State<ContentExpandable> createState() => _ContentExpandableState();
}

class _ContentExpandableState extends State<ContentExpandable> {
  late bool _open = widget.initiallyExpanded;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        InkWell(
          onTap: () => setState(() => _open = !_open),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Row(children: [
              Expanded(child: Text(widget.title, style: AppFonts.heading(20, color: AppColors.navy500))),
              AnimatedRotation(
                turns: _open ? 0.5 : 0,
                duration: motion(context, const Duration(milliseconds: 200)),
                child: const Icon(Icons.keyboard_arrow_down, color: AppColors.navy500),
              ),
            ]),
          ),
        ),
        AnimatedCrossFade(
          duration: motion(context, const Duration(milliseconds: 200)),
          crossFadeState: _open ? CrossFadeState.showSecond : CrossFadeState.showFirst,
          firstChild: const SizedBox(width: double.infinity),
          secondChild: Padding(padding: const EdgeInsets.only(bottom: 16), child: widget.child),
        ),
        Divider(height: 1, thickness: 1, color: AppColors.iconDisabled.withValues(alpha: 0.4)),
      ]);
}

/// "Location" row from the Figma event details: round photo, label, bold
/// place name and an outlined MAP button (the map is a later phase).
class LocationRow extends StatelessWidget {
  const LocationRow({super.key, required this.imageUrl, required this.location});
  final String imageUrl;
  final String location;

  @override
  Widget build(BuildContext context) => Row(children: [
        NetImage(imageUrl, width: 60, height: 60, radius: 30),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(context.tr('explore.location'), style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
            const SizedBox(height: 2),
            Text(location, style: AppFonts.heading(16, color: AppColors.navy500, height: 1.25)),
          ]),
        ),
        const SizedBox(width: 8),
        OutlinedButton(
          style: OutlinedButton.styleFrom(minimumSize: const Size(62, 40), padding: const EdgeInsets.symmetric(horizontal: 16)),
          onPressed: () => showMessage(context, 'common.comingSoon', kind: MessageKind.info),
          child: Text(context.tr('nav.map').toUpperCase()),
        ),
      ]);
}
