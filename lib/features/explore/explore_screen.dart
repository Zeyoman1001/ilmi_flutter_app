import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/providers.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../data/models/content_models.dart';

final _exhibitionFilterProvider = StateProvider.autoDispose<ExhibitionFilter>((_) => const ExhibitionFilter());

final _exhibitionsProvider = FutureProvider.autoDispose<List<Exhibition>>(
    (ref) => ref.watch(contentRepositoryProvider).exhibitions(ref.watch(_exhibitionFilterProvider)));

/// UC018 Explore: exhibitions managed by the centre (CMS).
class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});
  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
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
    return Scaffold(
      body: CustomScrollView(slivers: [
        SliverToBoxAdapter(
          child: Container(
            padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 20, 20, 24),
            decoration: const BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(context.tr('explore.label'),
                  style: const TextStyle(color: Colors.white70, fontSize: 12, letterSpacing: 1.5, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text(context.tr('explore.title'),
                  style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(context.tr('explore.subtitle'), style: const TextStyle(color: Colors.white70)),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(
                  child: TextField(
                    controller: _search,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search),
                      hintText: context.tr('explore.search'),
                      fillColor: Colors.white,
                      filled: true,
                    ),
                    onSubmitted: (v) => _setFilter(ExhibitionFilter(search: v, ageGroup: filter.ageGroup)),
                  ),
                ),
                const SizedBox(width: 8),
                Badge(
                  isLabelVisible: filter.ageGroup != null && filter.ageGroup != 'all',
                  smallSize: 8,
                  child: IconButton.filled(
                    style: IconButton.styleFrom(backgroundColor: Colors.white, foregroundColor: AppColors.primary),
                    tooltip: context.tr('explore.filterTitle'),
                    icon: const Icon(Icons.tune),
                    onPressed: () => _openFilter(filter),
                  ),
                ),
              ]),
            ]),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: SectionCard(
              icon: Icons.auto_awesome,
              title: context.tr('explore.whatsOn'),
              child: Text(context.tr('explore.whatsOnBody'), style: const TextStyle(color: AppColors.textSecondary)),
            ),
          ),
        ),
        ...value.when(
          loading: () => [const SliverFillRemaining(hasScrollBody: false, child: Center(child: CircularProgressIndicator()))],
          error: (_, __) => [
            SliverToBoxAdapter(
              child: EmptyState(
                message: context.tr('INF005'),
                action: OutlinedButton(onPressed: () => ref.invalidate(_exhibitionsProvider), child: Text(context.tr('common.retry'))),
              ),
            ),
          ],
          data: (list) {
            final trending = list.where((x) => x.isTrending).toList();
            return [
              if (trending.isNotEmpty) ...[
                _title(context.tr('explore.trending')),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 200,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      scrollDirection: Axis.horizontal,
                      itemCount: trending.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (_, i) => _TrendingTile(x: trending[i]),
                    ),
                  ),
                ),
              ],
              _title(context.tr('explore.exhibitions')),
              if (list.isEmpty)
                SliverToBoxAdapter(child: EmptyState(message: context.tr('INF004'), icon: Icons.museum_outlined))
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  sliver: SliverList.separated(
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (_, i) => _ExhibitionCard(x: list[i]),
                  ),
                ),
            ];
          },
        ),
      ]),
    );
  }

  Widget _title(String text) => SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
          child: Text(text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        ),
      );

  Future<void> _openFilter(ExhibitionFilter current) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(ctx.tr('explore.filterTitle'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            Text(ctx.tr('explore.ageGroup'), style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: [
              for (final g in const ['all', '6-12', '13-16', '17+'])
                ChoiceChip(
                  label: Text(g == 'all' ? ctx.tr('common.all') : g),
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

class _TrendingTile extends StatelessWidget {
  const _TrendingTile({required this.x});
  final Exhibition x;
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => context.push(Routes.exhibition(x.id)),
        child: SizedBox(
          width: 260,
          child: Stack(fit: StackFit.expand, children: [
            NetImage(x.imageUrl, radius: 16),
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Colors.black87]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(mainAxisAlignment: MainAxisAlignment.end, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Tag(x.wing.l(context.lang), icon: Icons.local_fire_department),
                const SizedBox(height: 6),
                Text(x.title.l(context.lang), style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
              ]),
            ),
          ]),
        ),
      );
}

class _ExhibitionCard extends StatelessWidget {
  const _ExhibitionCard({required this.x});
  final Exhibition x;
  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(Routes.exhibition(x.id)),
        child: Row(children: [
          NetImage(x.imageUrl, width: 110, height: 120),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(context.tr('explore.exhibition'),
                    style: const TextStyle(fontSize: 10, color: AppColors.primary, fontWeight: FontWeight.w700, letterSpacing: 1)),
                const SizedBox(height: 4),
                Text(x.title.l(lang), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(x.brief.l(lang), maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                const SizedBox(height: 6),
                Row(children: [
                  const Icon(Icons.place_outlined, size: 14, color: AppColors.textHint),
                  const SizedBox(width: 4),
                  Expanded(child: Text(x.location.l(lang), style: const TextStyle(fontSize: 11, color: AppColors.textHint), overflow: TextOverflow.ellipsis)),
                  Text(x.price.l(lang), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                ]),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}
