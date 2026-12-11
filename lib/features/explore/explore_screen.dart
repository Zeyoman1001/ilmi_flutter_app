import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import 'content_widgets.dart';

/// UC018 Explore landing (Figma "Explore"): navy header with the What's on
/// call to action, then the four content categories.
class ExploreScreen extends StatelessWidget {
  const ExploreScreen({super.key});

  /// Light grey of the category cards in the design.
  static const cardColor = Color(0xFFF3F5F6);

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final categories = [
      _Category(
        title: context.tr('content.cat.events'),
        body: context.tr('content.cat.eventsBody'),
        image: 'design_cat_events',
        dot: AppColors.lavenderWcag,
        onTap: () => context.push(Routes.whatsOn),
      ),
      _Category(
        title: context.tr('content.cat.activities'),
        body: context.tr('content.cat.activitiesBody'),
        image: 'design_cat_activities',
        dot: AppColors.seablue400,
        onTap: () => context.push(Routes.whatsOn),
      ),
      _Category(
        title: context.tr('explore.galleries'),
        body: context.tr('content.cat.galleriesBody'),
        image: 'design_cat_galleries',
        dot: AppColors.lime400,
        onTap: () => context.push(Routes.galleries),
      ),
      _Category(
        title: context.tr('content.cat.learning'),
        body: context.tr('content.cat.learningBody'),
        image: 'design_cat_learning',
        dot: AppColors.navy500,
        // Learning resources are not part of Phase 1.
        onTap: () => showMessage(context, 'common.comingSoon', kind: MessageKind.info),
      ),
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: CustomScrollView(slivers: [
          SliverToBoxAdapter(
            child: ColoredBox(
              color: AppColors.navy500,
              child: Column(children: [
                SizedBox(height: top + 24),
                Text(context.tr('nav.explore').toUpperCase(), style: AppFonts.heading(16, color: Colors.white)),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Image.asset('$figmaAsset/design_explore_header.png', fit: BoxFit.contain),
                ),
                Text(context.tr('content.landing.whatsOn'), style: AppFonts.heading(32, color: Colors.white, height: 1.2)),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: Text(context.tr('content.landing.whatsOnBody'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 16, height: 1.5, color: Colors.white)),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  style: FilledButton.styleFrom(minimumSize: const Size(168, 56), padding: const EdgeInsets.symmetric(horizontal: 24)),
                  onPressed: () => context.push(Routes.whatsOn),
                  child: Text(context.tr('content.landing.seeWhatsOn').toUpperCase()),
                ),
                const SizedBox(height: 32),
                const AngledEdge(color: AppColors.surface),
              ]),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            sliver: SliverList.separated(
              itemCount: categories.length,
              separatorBuilder: (_, __) => const SizedBox(height: 16),
              itemBuilder: (_, i) => _CategoryCard(c: categories[i]),
            ),
          ),
        ]),
      ),
    );
  }
}

class _Category {
  const _Category({required this.title, required this.body, required this.image, required this.dot, required this.onTap});
  final String title;
  final String body;
  final String image;
  final Color dot;
  final VoidCallback onTap;
}

/// Grey, slightly skewed category card with a coloured dot, title, text,
/// illustration and a round chevron.
class _CategoryCard extends StatelessWidget {
  const _CategoryCard({required this.c});
  final _Category c;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Semantics(
      button: true,
      label: c.title,
      child: GestureDetector(
        onTap: c.onTap,
        child: SizedBox(
          height: 168,
          child: Stack(children: [
            Positioned.fill(
              child: SvgPicture.asset(
                '$figmaAsset/promo_shape.svg',
                fit: BoxFit.fill,
                colorFilter: const ColorFilter.mode(ExploreScreen.cardColor, BlendMode.srcIn),
              ),
            ),
            Row(children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 20, 4, 16),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 11),
                      child: Container(width: 8, height: 8, decoration: BoxDecoration(color: c.dot, shape: BoxShape.circle)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(c.title, maxLines: 2, style: AppFonts.heading(22, color: AppColors.navy500, height: 1.15)),
                        const SizedBox(height: 6),
                        Text(c.body,
                            maxLines: 4,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13, height: 1.4, color: AppColors.textSecondary)),
                      ]),
                    ),
                  ]),
                ),
              ),
              SizedBox(
                width: 132,
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(top: 24, bottom: 8, end: 8),
                  child: Image.asset('$figmaAsset/${c.image}.png', fit: BoxFit.contain),
                ),
              ),
            ]),
            PositionedDirectional(
              top: 12,
              end: 12,
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: AppColors.navy500.withValues(alpha: 0.08), shape: BoxShape.circle),
                alignment: Alignment.center,
                // ic_arrow points left; it is the "forward" chevron only in RTL.
                child: Transform.flip(flipX: !rtl, child: const SvgIcon('ic_arrow', size: 24, color: AppColors.navy500)),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
