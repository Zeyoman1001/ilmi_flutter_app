import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/providers.dart';
import '../../core/router/app_router.dart';
import '../../core/state/auth_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../data/models/content_models.dart';

final homeContentProvider = FutureProvider.autoDispose<HomeContent>((ref) => ref.watch(contentRepositoryProvider).home());

final _periodProvider = StateProvider.autoDispose<EventPeriod>((_) => EventPeriod.today);

final _whatsOnProvider = FutureProvider.autoDispose<List<EventItem>>(
    (ref) => ref.watch(contentRepositoryProvider).whatsOn(ref.watch(_periodProvider)));

/// UC009 Home. Content is CMS-managed (mock until the backend Cms module
/// exposes endpoints).
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    final content = ref.watch(homeContentProvider);
    final lang = context.lang;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(homeContentProvider);
          ref.invalidate(_whatsOnProvider);
          await ref.read(homeContentProvider.future);
        },
        child: AsyncView<HomeContent>(
          value: content,
          onRetry: () => ref.invalidate(homeContentProvider),
          data: (home) => CustomScrollView(slivers: [
            SliverToBoxAdapter(child: _Header(
              name: auth.isGuest ? context.tr('home.guest') : (auth.profile?.firstName ?? ''),
              status: home.workingStatus.l(lang),
              showBell: !auth.isGuest,
            )),
            if (auth.isGuest && home.promoCards.isNotEmpty)
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 170,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                    scrollDirection: Axis.horizontal,
                    itemCount: home.promoCards.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (_, i) => _PromoTile(card: home.promoCards[i]),
                  ),
                ),
              ),
            SliverToBoxAdapter(child: _SectionTitle(home.whatsOnTitle.l(lang))),
            const SliverToBoxAdapter(child: _PeriodChips()),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 250,
                child: ref.watch(_whatsOnProvider).when(
                      loading: () => const Center(child: CircularProgressIndicator()),
                      error: (_, __) => Center(child: Text(context.tr('INF005'))),
                      data: (events) => _EventStrip(events: events),
                    ),
              ),
            ),
            if (home.trending.isNotEmpty) ...[
              SliverToBoxAdapter(child: _SectionTitle(home.trendingTitle.l(lang))),
              SliverToBoxAdapter(child: SizedBox(height: 250, child: _EventStrip(events: home.trending))),
            ],
            if (home.discover.isNotEmpty) ...[
              SliverToBoxAdapter(child: _SectionTitle(home.discoverTitle.l(lang))),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverList.separated(
                  itemCount: home.discover.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) => _DiscoverTile(card: home.discover[i]),
                ),
              ),
            ],
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ]),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.name, required this.status, required this.showBell});
  final String name;
  final String status;
  final bool showBell;

  @override
  Widget build(BuildContext context) {
    final date = DateFormat.yMMMMEEEEd(context.lang).format(DateTime.now());
    return Container(
      padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 16, 20, 20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [AppColors.primaryDark, AppColors.primary]),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const IlmiLogo(size: 36),
          const Spacer(),
          if (showBell)
            IconButton(
              color: Colors.white,
              icon: const Icon(Icons.notifications_none),
              onPressed: () => context.push(Routes.notifications),
            ),
        ]),
        const SizedBox(height: 16),
        Text(context.tr('home.hello', {'name': name}),
            style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text(date, style: const TextStyle(color: Colors.white70)),
        const SizedBox(height: 12),
        Tag(status, color: Colors.white24, textColor: Colors.white, icon: Icons.access_time),
      ]),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
        child: Text(text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
      );
}

class _PeriodChips extends ConsumerWidget {
  const _PeriodChips();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final period = ref.watch(_periodProvider);
    const keys = {EventPeriod.today: 'home.today', EventPeriod.thisWeek: 'home.thisWeek', EventPeriod.thisMonth: 'home.thisMonth'};
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Wrap(spacing: 8, children: [
        for (final e in keys.entries)
          ChoiceChip(
            label: Text(context.tr(e.value)),
            selected: period == e.key,
            onSelected: (_) => ref.read(_periodProvider.notifier).state = e.key,
          ),
      ]),
    );
  }
}

class _EventStrip extends StatelessWidget {
  const _EventStrip({required this.events});
  final List<EventItem> events;

  @override
  Widget build(BuildContext context) {
    if (events.isEmpty) return EmptyState(message: context.tr('INF004'), icon: Icons.event_busy);
    final lang = context.lang;
    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      scrollDirection: Axis.horizontal,
      itemCount: events.length,
      separatorBuilder: (_, __) => const SizedBox(width: 12),
      itemBuilder: (_, i) {
        final e = events[i];
        return SizedBox(
          width: 200,
          child: Card(
            clipBehavior: Clip.antiAlias,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Stack(children: [
                NetImage(e.imageUrl, height: 120, width: 200),
                if (e.isNew) const PositionedDirectional(top: 8, start: 8, child: Tag('NEW')),
              ]),
              Padding(
                padding: const EdgeInsets.all(10),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(e.category.l(lang).toUpperCase(),
                      style: const TextStyle(fontSize: 10, color: AppColors.primary, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(e.title.l(lang), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Row(children: [
                    Text(DateFormat.MMMd(lang).add_jm().format(e.startsAt),
                        style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                    const Spacer(),
                    Text(e.price.l(lang), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                  ]),
                ]),
              ),
            ]),
          ),
        );
      },
    );
  }
}

class _PromoTile extends StatelessWidget {
  const _PromoTile({required this.card});
  final PromoCard card;
  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    return GestureDetector(
      onTap: () => _openLink(context, card.cta.link),
      child: SizedBox(
        width: 280,
        child: Stack(fit: StackFit.expand, children: [
          NetImage(card.imageUrl, radius: 16),
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black87]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.end, children: [
              Tag(card.label.l(lang)),
              const SizedBox(height: 6),
              Text(card.title.l(lang), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
              Text(card.cta.label.l(lang), style: const TextStyle(color: Colors.white70, fontSize: 12)),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _DiscoverTile extends StatelessWidget {
  const _DiscoverTile({required this.card});
  final DiscoverCard card;
  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => _openLink(context, card.link),
      child: Container(
        height: 110,
        decoration: BoxDecoration(color: Color(card.color), borderRadius: BorderRadius.circular(16)),
        child: Row(children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(card.label.l(lang).toUpperCase(), style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(card.title.l(lang), style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
              ]),
            ),
          ),
          NetImage(card.imageUrl, width: 110, height: 110, radius: 16),
        ]),
      ),
    );
  }
}

/// CMS links are in-app routes; external URLs are a TODO (url_launcher).
void _openLink(BuildContext context, String link) {
  const tabs = [Routes.home, Routes.updates, Routes.explore, Routes.family, Routes.account];
  if (tabs.contains(link)) {
    context.go(link);
  } else if (link.startsWith('/')) {
    context.push(link);
  }
}
