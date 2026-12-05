import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/providers.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../data/models/content_models.dart';

final updatesFilterProvider = StateProvider<UpdatesFilter>((_) => const UpdatesFilter());

final updatesProvider = FutureProvider.autoDispose<List<UpdateItem>>(
    (ref) => ref.watch(contentRepositoryProvider).updates(ref.watch(updatesFilterProvider)));

/// All categories, used by the filter sheet. TODO(cms): category lookup endpoint.
final _allUpdatesProvider = FutureProvider.autoDispose<List<UpdateItem>>(
    (ref) => ref.watch(contentRepositoryProvider).updates(const UpdatesFilter()));

/// UC010 Updates (news + announcements).
class UpdatesScreen extends ConsumerWidget {
  const UpdatesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(updatesFilterProvider);
    final items = ref.watch(updatesProvider);
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 76,
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(context.tr('updates.title'), style: const TextStyle(fontWeight: FontWeight.w800)),
          Text(context.tr('updates.subtitle'), style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
        ]),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 12),
            child: Badge(
              isLabelVisible: !filter.isEmpty,
              smallSize: 8,
              child: IconButton.filledTonal(
                tooltip: context.tr('updates.filter'),
                icon: const Icon(Icons.tune),
                onPressed: () => _openFilter(context, ref),
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.refresh(updatesProvider.future),
        child: AsyncView<List<UpdateItem>>(
          value: items,
          onRetry: () => ref.invalidate(updatesProvider),
          data: (list) => list.isEmpty
              ? ListView(children: [EmptyState(message: context.tr('INF004'), icon: Icons.campaign_outlined)])
              : ListView.separated(
                  padding: const EdgeInsets.all(20),
                  itemCount: list.length + 1,
                  separatorBuilder: (_, __) => const SizedBox(height: 14),
                  itemBuilder: (_, i) => i == 0
                      ? Text(context.tr('updates.count', {'n': '${list.length}'}),
                          style: const TextStyle(color: AppColors.textSecondary))
                      : UpdateCard(item: list[i - 1]),
                ),
        ),
      ),
    );
  }

  void _openFilter(BuildContext context, WidgetRef ref) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (_) => const _FilterSheet(),
      );
}

String updateTypeKey(UpdateType t) => t == UpdateType.news ? 'updates.news' : 'updates.announcement';

class UpdateCard extends StatelessWidget {
  const UpdateCard({super.key, required this.item});
  final UpdateItem item;

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(Routes.update(item.id)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          NetImage(item.imageUrl, height: 160, width: double.infinity),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Wrap(spacing: 6, children: [
                Tag(context.tr(updateTypeKey(item.type))),
                Tag(item.category.l(lang), color: AppColors.background, textColor: AppColors.textSecondary),
              ]),
              const SizedBox(height: 8),
              Text(item.title.l(lang), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(item.brief.l(lang), maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.textSecondary)),
              const SizedBox(height: 8),
              Text(DateFormat.yMMMd(lang).format(item.publishedAt),
                  style: const TextStyle(fontSize: 12, color: AppColors.textHint)),
            ]),
          ),
        ]),
      ),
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
          padding: const EdgeInsets.only(top: 18, bottom: 8),
          child: Text(context.tr(k), style: const TextStyle(fontSize: 12, letterSpacing: 1, fontWeight: FontWeight.w700, color: AppColors.textHint)),
        );

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.8,
        builder: (_, controller) => Column(children: [
          Expanded(
            child: ListView(controller: controller, padding: const EdgeInsets.all(20), children: [
              Row(children: [
                Text(context.tr('updates.filterTitle'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                const Spacer(),
                TextButton(
                  onPressed: () => setState(() {
                    _f = const UpdatesFilter();
                    _search.clear();
                  }),
                  child: Text(context.tr('updates.clearAll')),
                ),
              ]),
              const SizedBox(height: 8),
              TextField(
                controller: _search,
                decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: context.tr('updates.search')),
                onChanged: (v) => setState(() => _f = _f.copyWith(search: v)),
              ),
              label('updates.type'),
              Wrap(spacing: 8, children: [
                for (final t in UpdateType.values)
                  FilterChip(
                    label: Text(context.tr(updateTypeKey(t))),
                    selected: _f.types.contains(t),
                    onSelected: (sel) => setState(() => _f = _f.copyWith(types: _toggle(_f.types, t, sel))),
                  ),
              ]),
              label('updates.category'),
              Wrap(spacing: 8, runSpacing: 4, children: [
                for (final e in categories.entries)
                  FilterChip(
                    label: Text(e.value.l(lang)),
                    selected: _f.categories.contains(e.key),
                    onSelected: (sel) => setState(() => _f = _f.copyWith(categories: _toggle(_f.categories, e.key, sel))),
                  ),
              ]),
              label('updates.date'),
              Wrap(spacing: 8, runSpacing: 4, children: [
                for (final d in const ['last7', 'last30', 'last3m', 'older'])
                  ChoiceChip(
                    label: Text(context.tr('updates.$d')),
                    selected: _f.dateRange == d,
                    onSelected: (sel) => setState(() => _f = sel ? _f.copyWith(dateRange: d) : _f.copyWith(clearDate: true)),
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
                child: Text(context.tr('updates.show', {'n': snap.hasData ? '${snap.data!.length}' : '…'})),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  static Set<T> _toggle<T>(Set<T> s, T v, bool on) => on ? {...s, v} : ({...s}..remove(v));
}
