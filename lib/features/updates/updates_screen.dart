import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../core/l10n/app_localizations.dart';
import '../../core/providers.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../data/models/content_models.dart';
import '../explore/content_widgets.dart';

final updatesFilterProvider = StateProvider<UpdatesFilter>((_) => const UpdatesFilter());

final updatesProvider = FutureProvider.autoDispose<List<UpdateItem>>(
    (ref) => ref.watch(contentRepositoryProvider).updates(ref.watch(updatesFilterProvider)));

/// All categories, used by the filter sheet. TODO(cms): category lookup endpoint.
final _allUpdatesProvider = FutureProvider.autoDispose<List<UpdateItem>>(
    (ref) => ref.watch(contentRepositoryProvider).updates(const UpdatesFilter()));

/// UC010 Updates (news + announcements). Styled after the Figma Explore list
/// screens (gray header, content switcher, "Event list big" tiles).
class UpdatesScreen extends ConsumerStatefulWidget {
  const UpdatesScreen({super.key});

  @override
  ConsumerState<UpdatesScreen> createState() => _UpdatesScreenState();
}

class _UpdatesScreenState extends ConsumerState<UpdatesScreen> {
  late final _search = TextEditingController(text: ref.read(updatesFilterProvider).search);

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _setFilter(UpdatesFilter f) => ref.read(updatesFilterProvider.notifier).state = f;

  @override
  Widget build(BuildContext context) {
    // Keep the inline search box in sync with the filter sheet.
    ref.listen(updatesFilterProvider, (_, next) {
      if (_search.text != next.search) _search.text = next.search;
    });
    final filter = ref.watch(updatesFilterProvider);
    final items = ref.watch(updatesProvider);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        toolbarHeight: 64,
        leadingWidth: 64,
        leading: const Padding(padding: EdgeInsetsDirectional.only(start: 16), child: Center(child: ContentBackButton())),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 16),
            child: RoundIconButton(
              tooltip: context.tr('updates.filter'),
              icon: Icons.tune,
              showDot: !filter.isEmpty,
              onTap: () => _openFilter(context),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.refresh(updatesProvider.future),
        child: CustomScrollView(physics: const AlwaysScrollableScrollPhysics(), slivers: [
          SliverToBoxAdapter(child: _header(context, filter)),
          ...items.when(
            loading: () => [
              const SliverFillRemaining(
                  hasScrollBody: false,
                  child: ColoredBox(color: AppColors.surface, child: Center(child: CircularProgressIndicator()))),
            ],
            error: (_, __) => [
              SliverFillRemaining(
                hasScrollBody: false,
                child: ColoredBox(
                  color: AppColors.surface,
                  child: EmptyState(
                    message: context.tr('INF005'),
                    action: OutlinedButton(
                        onPressed: () => ref.invalidate(updatesProvider), child: Text(context.tr('common.retry'))),
                  ),
                ),
              ),
            ],
            data: (list) => [
              if (list.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: ColoredBox(
                    color: AppColors.surface,
                    child: EmptyState(message: context.tr('INF004'), icon: Icons.campaign_outlined),
                  ),
                )
              else ...[
                DecoratedSliver(
                  decoration: const BoxDecoration(color: AppColors.surface),
                  sliver: SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                    sliver: SliverList.separated(
                      itemCount: list.length + 1,
                      separatorBuilder: (_, i) => i == 0 ? const SizedBox(height: 16) : const ContentDivider(),
                      itemBuilder: (_, i) => i == 0
                          ? Text(context.tr('updates.count', {'n': '${list.length}'}),
                              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary))
                          : UpdateCard(item: list[i - 1]),
                    ),
                  ),
                ),
                const SliverFillRemaining(
                  hasScrollBody: false,
                  fillOverscroll: true,
                  child: ColoredBox(color: AppColors.surface),
                ),
              ],
            ],
          ),
        ]),
      ),
    );
  }

  /// Title, search and type switcher on gray, then the angled edge to white.
  Widget _header(BuildContext context, UpdatesFilter filter) {
    final all = filter.types.isEmpty;
    Widget chip(String label, bool selected, VoidCallback onTap) => ChoiceChip(
          label: Text(label),
          labelStyle: AppFonts.heading(14, color: selected ? AppColors.navy700 : AppColors.navy500),
          selected: selected,
          onSelected: (_) => onTap(),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(context.tr('updates.title'), style: AppFonts.heading(32, height: 1.25)),
          const SizedBox(height: 4),
          Text(context.tr('updates.subtitle'), style: const TextStyle(fontSize: 16, color: AppColors.textSecondary)),
          const SizedBox(height: 16),
          TextField(
            controller: _search,
            textInputAction: TextInputAction.search,
            style: const TextStyle(fontSize: 16, color: AppColors.navy700),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search, color: AppColors.navy500),
              hintText: context.tr('updates.search'),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.s), borderSide: BorderSide.none),
              enabledBorder:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.s), borderSide: BorderSide.none),
              suffixIcon: filter.search.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close, color: AppColors.navy500),
                      onPressed: () => _setFilter(filter.copyWith(search: '')),
                    ),
            ),
            onSubmitted: (v) => _setFilter(filter.copyWith(search: v.trim())),
          ),
          const SizedBox(height: 16),
        ]),
      ),
      // Content switcher (Figma "contentSwitcher"): All / News / Announcement.
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(children: [
          chip(context.tr('content.updates.all'), all, () => _setFilter(filter.copyWith(types: const {}))),
          for (final t in UpdateType.values) ...[
            const SizedBox(width: 8),
            chip(context.tr(updateTypeKey(t)), !all && filter.types.length == 1 && filter.types.contains(t),
                () => _setFilter(filter.copyWith(types: {t}))),
          ],
        ]),
      ),
      const SizedBox(height: 20),
      const AngledEdge(color: AppColors.surface),
    ]);
  }

  void _openFilter(BuildContext context) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: AppColors.surface,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        builder: (_) => const _FilterSheet(),
      );
}

String updateTypeKey(UpdateType t) => t == UpdateType.news ? 'updates.news' : 'updates.announcement';

/// "Event list big" tile: 343 wide image, category line + type tag, title,
/// brief and date.
class UpdateCard extends StatelessWidget {
  const UpdateCard({super.key, required this.item});
  final UpdateItem item;

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.m),
      onTap: () => context.push(Routes.update(item.id)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AspectRatio(
          aspectRatio: 343 / 191,
          child: Stack(fit: StackFit.expand, children: [
            NetImage(item.imageUrl, radius: AppRadius.m),
            PositionedDirectional(
              top: 12,
              start: 12,
              child: ContentTag(context.tr(updateTypeKey(item.type)), background: AppColors.surface, radius: AppRadius.xs),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        CategoryLine(text: item.category.l(lang)),
        const SizedBox(height: 6),
        Text(item.title.l(lang),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppFonts.heading(20, color: AppColors.navy500, height: 1.2)),
        const SizedBox(height: 6),
        Text(item.brief.l(lang),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 14, height: 1.43, color: AppColors.textSecondary)),
        const SizedBox(height: 8),
        Text(DateFormat('EEE, d MMM yyyy', lang).format(item.publishedAt),
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
      ]),
    );
  }
}

class _FilterSheet extends ConsumerStatefulWidget {
  const _FilterSheet();
  @override
  ConsumerState<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends ConsumerState<_FilterSheet> {
  late UpdatesFilter _f = ref.read(updatesFilterProvider);
  late final _search = TextEditingController(text: _f.search);
  UpdatesFilter? _previewFor;
  Future<List<UpdateItem>>? _preview;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    final all = ref.watch(_allUpdatesProvider).valueOrNull ?? const [];
    final categories = {for (final u in all) u.category.en: u.category};
    if (!identical(_previewFor, _f)) {
      _previewFor = _f;
      _preview = ref.read(contentRepositoryProvider).updates(_f);
    }

    Widget label(String k) => Padding(
          padding: const EdgeInsets.only(top: 24, bottom: 12),
          child: Text(context.tr(k), style: AppFonts.heading(12, color: AppColors.textSecondary).copyWith(letterSpacing: 1)),
        );
    TextStyle chipStyle(bool selected) => AppFonts.heading(14, color: selected ? AppColors.navy700 : AppColors.navy500);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.8,
        builder: (_, controller) => Column(children: [
          Expanded(
            child: ListView(controller: controller, padding: const EdgeInsets.fromLTRB(16, 24, 16, 16), children: [
              Row(children: [
                Expanded(child: Text(context.tr('updates.filterTitle'), style: AppFonts.heading(24, height: 1.33))),
                TextButton(
                  onPressed: () => setState(() {
                    _f = const UpdatesFilter();
                    _search.clear();
                  }),
                  child: Text(
                    context.tr('updates.clearAll').toUpperCase(),
                    style: AppFonts.heading(12, color: AppColors.navy500).copyWith(
                      decoration: TextDecoration.underline,
                      decorationColor: AppColors.navy500,
                    ),
                  ),
                ),
              ]),
              const SizedBox(height: 16),
              TextField(
                controller: _search,
                decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search, color: AppColors.navy500), hintText: context.tr('updates.search')),
                onChanged: (v) => setState(() => _f = _f.copyWith(search: v)),
              ),
              label('updates.type'),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final t in UpdateType.values)
                  FilterChip(
                    label: Text(context.tr(updateTypeKey(t))),
                    labelStyle: chipStyle(_f.types.contains(t)),
                    selected: _f.types.contains(t),
                    onSelected: (sel) => setState(() => _f = _f.copyWith(types: _toggle(_f.types, t, sel))),
                  ),
              ]),
              label('updates.category'),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final e in categories.entries)
                  FilterChip(
                    label: Text(e.value.l(lang)),
                    labelStyle: chipStyle(_f.categories.contains(e.key)),
                    selected: _f.categories.contains(e.key),
                    onSelected: (sel) =>
                        setState(() => _f = _f.copyWith(categories: _toggle(_f.categories, e.key, sel))),
                  ),
              ]),
              label('updates.date'),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final d in const ['last7', 'last30', 'last3m', 'older'])
                  ChoiceChip(
                    label: Text(context.tr('updates.$d')),
                    labelStyle: chipStyle(_f.dateRange == d),
                    selected: _f.dateRange == d,
                    onSelected: (sel) =>
                        setState(() => _f = sel ? _f.copyWith(dateRange: d) : _f.copyWith(clearDate: true)),
                  ),
              ]),
            ]),
          ),
          BottomAction(
            child: FutureBuilder<List<UpdateItem>>(
              future: _preview,
              builder: (_, snap) => FilledButton(
                onPressed: () {
                  ref.read(updatesFilterProvider.notifier).state = _f;
                  Navigator.pop(context);
                },
                child: Text(
                    context.tr('updates.show', {'n': snap.hasData ? '${snap.data!.length}' : '…'}).toUpperCase()),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  static Set<T> _toggle<T>(Set<T> s, T v, bool on) => on ? {...s, v} : ({...s}..remove(v));
}
