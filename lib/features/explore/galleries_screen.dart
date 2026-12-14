import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../core/l10n/app_localizations.dart';
import '../../core/providers.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../data/models/content_models.dart';
import 'content_widgets.dart';

final _exhibitionFilterProvider = StateProvider.autoDispose<ExhibitionFilter>((_) => const ExhibitionFilter());

final _exhibitionsProvider = FutureProvider.autoDispose<List<Exhibition>>(
    (ref) => ref.watch(contentRepositoryProvider).exhibitions(ref.watch(_exhibitionFilterProvider)));

/// UC018 Galleries & Gardens: exhibitions managed by the centre (CMS),
/// opened from the Explore landing.
///
/// Figma: "Explore" (8407:29704) for the gray header + What's on intro and
/// "Explore/Galleries and Gardens" (8864:71778) for the 2-column exhibit grid
/// and the gray "Trending" list.
class GalleriesScreen extends ConsumerStatefulWidget {
  const GalleriesScreen({super.key});
  @override
  ConsumerState<GalleriesScreen> createState() => _GalleriesScreenState();
}

class _GalleriesScreenState extends ConsumerState<GalleriesScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _setFilter(ExhibitionFilter f) => ref.read(_exhibitionFilterProvider.notifier).state = f;

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(_exhibitionFilterProvider);
    final value = ref.watch(_exhibitionsProvider);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: CustomScrollView(slivers: [
          SliverToBoxAdapter(child: _header(context, filter)),
          ...value.when(
            loading: () => [
              const SliverFillRemaining(hasScrollBody: false, child: Center(child: CircularProgressIndicator())),
            ],
            error: (_, __) => [
              SliverToBoxAdapter(
                child: EmptyState(
                  message: context.tr('INF005'),
                  action: OutlinedButton(
                      onPressed: () => ref.invalidate(_exhibitionsProvider), child: Text(context.tr('common.retry'))),
                ),
              ),
            ],
            data: (list) {
              final trending = list.where((x) => x.isTrending).toList();
              return [
                SliverToBoxAdapter(
                  child: ContentSectionTitle(context.tr('explore.exhibitions'),
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16)),
                ),
                if (list.isEmpty)
                  SliverToBoxAdapter(child: EmptyState(message: context.tr('INF004'), icon: Icons.museum_outlined))
                else
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverList.separated(
                      itemCount: (list.length + 1) ~/ 2,
                      separatorBuilder: (_, __) => const ContentDivider(),
                      itemBuilder: (_, row) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Expanded(child: _ExhibitTile(x: list[row * 2])),
                        const SizedBox(width: 12),
                        Expanded(child: row * 2 + 1 < list.length ? _ExhibitTile(x: list[row * 2 + 1]) : const SizedBox()),
                      ]),
                    ),
                  ),
                if (trending.isNotEmpty) ...[
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.only(top: 32),
                      child: AngledEdge(color: AppColors.background),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: ColoredBox(
                      color: AppColors.background,
                      child: ContentSectionTitle(context.tr('content.explore.trending'),
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20)),
                    ),
                  ),
                  DecoratedSliver(
                    decoration: const BoxDecoration(color: AppColors.background),
                    sliver: SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                      sliver: SliverList.separated(
                        itemCount: trending.length,
                        separatorBuilder: (_, __) => const ContentDivider(),
                        itemBuilder: (_, i) => _TrendingRow(x: trending[i]),
                      ),
                    ),
                  ),
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    fillOverscroll: true,
                    child: ColoredBox(color: AppColors.background),
                  ),
                ] else
                  const SliverToBoxAdapter(child: SizedBox(height: 32)),
              ];
            },
          ),
        ]),
      ),
    );
  }

  /// Gray top area: title, search + filter, What's on intro, then the angled
  /// edge into the white sheet.
  Widget _header(BuildContext context, ExhibitionFilter filter) => ColoredBox(
        color: AppColors.background,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 16, 16, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                const ContentBackButton(),
                Expanded(
                  child: Text(context.tr('explore.galleries').toUpperCase(),
                      textAlign: TextAlign.center, style: AppFonts.heading(16, color: AppColors.navy500)),
                ),
                RoundIconButton(
                  tooltip: context.tr('explore.filterTitle'),
                  icon: Icons.tune,
                  showDot: filter.ageGroup != null && filter.ageGroup != 'all',
                  onTap: () => _openFilter(filter),
                ),
              ]),
              const SizedBox(height: 16),
              TextField(
                controller: _search,
                textInputAction: TextInputAction.search,
                style: const TextStyle(fontSize: 16, color: AppColors.navy700),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search, color: AppColors.navy500),
                  hintText: context.tr('explore.search'),
                  fillColor: AppColors.surface,
                  filled: true,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.s), borderSide: BorderSide.none),
                  enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.s), borderSide: BorderSide.none),
                ),
                onSubmitted: (v) => _setFilter(ExhibitionFilter(search: v, ageGroup: filter.ageGroup)),
              ),
              const SizedBox(height: 20),
            ]),
          ),
          const AngledEdge(color: AppColors.surface),
        ]),
      );

  Future<void> _openFilter(ExhibitionFilter current) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(ctx.tr('explore.filterTitle'), style: AppFonts.heading(24, height: 1.33)),
            const SizedBox(height: 20),
            Text(ctx.tr('explore.ageGroup'), style: AppFonts.heading(16, color: AppColors.navy700)),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final g in const ['all', '6-12', '13-16', '17+'])
                ChoiceChip(
                  label: Text(g == 'all' ? ctx.tr('common.all') : g),
                  labelStyle: AppFonts.heading(14,
                      color: (current.ageGroup ?? 'all') == g ? AppColors.navy700 : AppColors.navy500),
                  selected: (current.ageGroup ?? 'all') == g,
                  onSelected: (_) => Navigator.pop(ctx, g),
                ),
            ]),
            // TODO: date range filter (from / to) per SRS UC018.
          ]),
        ),
      ),
    );
    if (picked != null) _setFilter(ExhibitionFilter(search: current.search, ageGroup: picked));
  }
}

/// 2-column "event tile" from Galleries and Gardens: image, wing, title.
class _ExhibitTile extends StatelessWidget {
  const _ExhibitTile({required this.x});
  final Exhibition x;

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.m),
      onTap: () => context.push(Routes.exhibition(x.id)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AspectRatio(
          aspectRatio: 165.5 / 104,
          child: Stack(fit: StackFit.expand, children: [
            NetImage(x.imageUrl, radius: AppRadius.m),
            if (x.minAge != null)
              PositionedDirectional(
                top: 6,
                start: 6,
                child: ContentTag(context.tr('content.explore.ages', {'n': '${x.minAge}'}),
                    background: AppColors.surface, radius: AppRadius.xs),
              ),
          ]),
        ),
        const SizedBox(height: 8),
        CategoryLine(text: x.wing.l(lang)),
        const SizedBox(height: 4),
        Text(x.title.l(lang),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppFonts.heading(16, color: AppColors.navy500, height: 1.25)),
      ]),
    );
  }
}

/// Trending row: 135x136 thumb + title, wing, dates and price.
class _TrendingRow extends StatelessWidget {
  const _TrendingRow({required this.x});
  final Exhibition x;

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    return InkWell(
      onTap: () => context.push(Routes.exhibition(x.id)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Stack(children: [
          NetImage(x.imageUrl, width: 135, height: 136, radius: AppRadius.m),
          if (x.minAge != null)
            PositionedDirectional(
              top: 6,
              start: 5,
              child: ContentTag(context.tr('content.explore.ages', {'n': '${x.minAge}'}),
                  background: AppColors.surface, radius: AppRadius.xs),
            ),
        ]),
        const SizedBox(width: 8),
        Expanded(
          child: SizedBox(
            height: 136,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(x.title.l(lang),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.heading(16, color: AppColors.navy500, height: 1.25)),
              const SizedBox(height: 8),
              CategoryLine(text: x.wing.l(lang)),
              const Spacer(),
              if (x.availableTo != null)
                Text(context.tr('content.explore.until', {'date': DateFormat('d MMM yyyy', lang).format(x.availableTo!)}),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              Text(x.location.l(lang),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              const SizedBox(height: 4),
              Text(x.price.l(lang), style: AppFonts.heading(12, color: AppColors.navy500)),
            ]),
          ),
        ),
      ]),
    );
  }
}
