import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../core/l10n/app_localizations.dart';
import '../../core/providers.dart';
import '../../core/router/app_router.dart';
import '../../core/state/auth_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../data/models/content_models.dart';
import '../events/event_widgets.dart' show openEvent;

final homeContentProvider =
    FutureProvider.autoDispose<HomeContent>((ref) => ref.watch(contentRepositoryProvider).home());

final _periodProvider = StateProvider.autoDispose<EventPeriod>((_) => EventPeriod.today);

final _whatsOnProvider = FutureProvider.autoDispose<List<EventItem>>(
    (ref) => ref.watch(contentRepositoryProvider).whatsOn(ref.watch(_periodProvider)));

/// UC009 Home ("my ilmi" frame in Figma). Content is CMS-managed (mock until
/// the backend Cms module exposes endpoints).
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    final content = ref.watch(homeContentProvider);
    final lang = context.lang;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.surface,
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
              SliverToBoxAdapter(
                child: _Header(
                  name: auth.isGuest ? context.tr('home.guest') : (auth.profile?.firstName ?? ''),
                  status: home.workingStatus.l(lang),
                  // SRS UC009: promotional cards in the header are for guests only.
                  promos: auth.isGuest ? home.promoCards : const [],
                ),
              ),
              SliverToBoxAdapter(
                child: _SectionTitle(home.whatsOnTitle.l(lang), onSeeAll: () => context.push(Routes.whatsOn)),
              ),
              const SliverToBoxAdapter(child: _PeriodChips()),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 372,
                  child: ref.watch(_whatsOnProvider).when(
                        loading: () => const Center(child: CircularProgressIndicator()),
                        error: (_, __) => Center(child: Text(context.tr('INF005'))),
                        data: (events) => _WhatsOnStrip(events: events),
                      ),
                ),
              ),
              if (home.trending.isNotEmpty) ...[
                SliverToBoxAdapter(child: _SectionTitle(context.tr('home.recommended'))),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverList.separated(
                    itemCount: home.trending.length,
                    separatorBuilder: (_, __) =>
                        Divider(height: 32, color: AppColors.iconDisabled.withValues(alpha: 0.4)),
                    itemBuilder: (_, i) => _RecommendedRow(event: home.trending[i]),
                  ),
                ),
              ],
              if (home.discover.isNotEmpty) ...[
                SliverToBoxAdapter(child: _SectionTitle(home.discoverTitle.l(lang))),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverList.separated(
                    itemCount: home.discover.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 16),
                    itemBuilder: (_, i) => _DiscoverCard(card: home.discover[i]),
                  ),
                ),
              ],
              const SliverToBoxAdapter(child: SizedBox(height: 32)),
            ]),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Header (navy)
// ---------------------------------------------------------------------------

class _Header extends StatelessWidget {
  const _Header({required this.name, required this.status, required this.promos});
  final String name;
  final String status;
  final List<PromoCard> promos;

  @override
  Widget build(BuildContext context) {
    final date = DateFormat('EEEE, d MMMM', context.lang).format(DateTime.now());
    return ColoredBox(
      color: AppColors.navy500,
      child: Column(children: [
        Padding(
          padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 8, 16, 0),
          child: Column(children: [
            // Top bar: logo + QR / cart / profile.
            Row(children: [
              const IlmiLogo(size: 38, onDark: true),
              const Spacer(),
              _HeaderButton(
                  icon: 'ic_qr',
                  tooltip: 'QR',
                  onTap: () => showMessage(context, 'common.comingSoon', kind: MessageKind.info)),
              const SizedBox(width: 8),
              _HeaderButton(
                  icon: 'ic_cart',
                  tooltip: 'Cart',
                  onTap: () => showMessage(context, 'common.comingSoon', kind: MessageKind.info)),
              const SizedBox(width: 8),
              _HeaderButton(
                  icon: 'ic_profile', tooltip: context.tr('nav.account'), onTap: () => context.push(Routes.account)),
            ]),
            const SizedBox(height: 24),
            Text(context.tr('home.helloLine'), style: const TextStyle(color: Colors.white, fontSize: 16)),
            const SizedBox(height: 4),
            Text(name, textAlign: TextAlign.center, style: AppFonts.heading(32, color: Colors.white, height: 1.25)),
            const SizedBox(height: 24),
            Row(children: [
              // Opening hours come from the CMS; the real backend has no source yet, so hide an empty pill.
              if (status.isNotEmpty)
              Container(
                height: 36,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(AppRadius.s),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const SvgIcon('ic_clock', size: 20),
                  const SizedBox(width: 8),
                  Text(status, style: AppFonts.heading(12, color: Colors.white)),
                ]),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(date,
                    textAlign: TextAlign.end,
                    overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: AppColors.lavender25)),
              ),
            ]),
            const SizedBox(height: 16),
            _DiscoverField(onTap: () => context.go(Routes.explore)),
            if (promos.isNotEmpty) ...[
              const SizedBox(height: 16),
              _PromoCarousel(cards: promos),
            ],
            const SizedBox(height: 24),
          ]),
        ),
        // White sheet with a rounded top, as in the design.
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

class _HeaderButton extends StatelessWidget {
  const _HeaderButton({required this.icon, required this.tooltip, required this.onTap});
  final String icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(color: AppColors.navy500.withValues(alpha: 0.24), blurRadius: 12, offset: const Offset(0, 4))
            ],
          ),
          child: Material(
            color: AppColors.navy400,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: SizedBox(width: tapSize(context), height: tapSize(context), child: Center(child: SvgIcon(icon))),
            ),
          ),
        ),
      );
}

/// "Discover ilmi" search entry; opens Explore (UC018 has the real search).
class _DiscoverField extends StatelessWidget {
  const _DiscoverField({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.s),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.s),
          onTap: onTap,
          child: SizedBox(
            height: 56,
            child: Row(children: [
              const SizedBox(width: 12),
              Image.asset('$figmaAsset/search_orb.png', width: 32, height: 32),
              const SizedBox(width: 12),
              Text(context.tr('home.discoverIlmi'),
                  style: const TextStyle(fontSize: 16, color: AppColors.textSecondary)),
            ]),
          ),
        ),
      );
}

class _PromoCarousel extends StatefulWidget {
  const _PromoCarousel({required this.cards});
  final List<PromoCard> cards;

  @override
  State<_PromoCarousel> createState() => _PromoCarouselState();
}

class _PromoCarouselState extends State<_PromoCarousel> {
  int _page = 0;
  static const _colors = [AppColors.seablue400, AppColors.lime200, AppColors.lavender25];

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    return Column(children: [
      SizedBox(
        height: 161,
        child: PageView.builder(
          itemCount: widget.cards.length,
          onPageChanged: (i) => setState(() => _page = i),
          itemBuilder: (_, i) {
            final card = widget.cards[i];
            return _AngledCard(
              color: _colors[i % _colors.length],
              onTap: () => _openLink(context, card.cta.link),
              child: Row(children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(20, 18, 8, 16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(card.label.l(lang), style: const TextStyle(fontSize: 12, color: AppColors.navy700)),
                      const SizedBox(height: 4),
                      Text(card.title.l(lang),
                          maxLines: 2, overflow: TextOverflow.ellipsis, style: AppFonts.heading(16, height: 1.25)),
                      const Spacer(),
                      _SmallButton(
                        label: context.tr('home.seeMore'),
                        background: AppColors.surface,
                        foreground: AppColors.navy500,
                        onTap: () => _openLink(context, card.cta.link),
                      ),
                    ]),
                  ),
                ),
                NetImage(card.imageUrl, width: 140, height: 161, radius: AppRadius.m),
              ]),
            );
          },
        ),
      ),
      if (widget.cards.length > 1) ...[
        const SizedBox(height: 12),
        _Dots(count: widget.cards.length, index: _page, onDark: true),
      ],
    ]);
  }
}

// ---------------------------------------------------------------------------
// Sections
// ---------------------------------------------------------------------------

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text, {this.onSeeAll});
  final String text;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
        child: Row(children: [
          Expanded(child: Text(text, style: AppFonts.heading(24, height: 1.33))),
          if (onSeeAll != null)
            InkWell(
              onTap: onSeeAll,
              child: Text(
                context.tr('home.seeAll').toUpperCase(),
                style: AppFonts.heading(12, color: AppColors.navy500).copyWith(
                  decoration: TextDecoration.underline,
                  decorationColor: AppColors.navy500,
                ),
              ),
            ),
        ]),
      );
}

class _PeriodChips extends ConsumerWidget {
  const _PeriodChips();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final period = ref.watch(_periodProvider);
    const keys = {
      EventPeriod.today: 'home.today',
      EventPeriod.thisWeek: 'home.thisWeek',
      EventPeriod.thisMonth: 'home.thisMonth'
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Wrap(spacing: 8, children: [
        for (final e in keys.entries)
          ChoiceChip(
            label: Text(context.tr(e.value)),
            labelStyle: AppFonts.heading(14, color: period == e.key ? AppColors.navy700 : AppColors.navy500),
            selected: period == e.key,
            onSelected: (_) => ref.read(_periodProvider.notifier).state = e.key,
          ),
      ]),
    );
  }
}

/// What's on: horizontal 283px cards with a 191px image.
class _WhatsOnStrip extends StatefulWidget {
  const _WhatsOnStrip({required this.events});
  final List<EventItem> events;

  @override
  State<_WhatsOnStrip> createState() => _WhatsOnStripState();
}

class _WhatsOnStripState extends State<_WhatsOnStrip> {
  static const _cardWidth = 283.0;
  static const _gap = 16.0;
  final _ctrl = ScrollController();
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _ctrl.addListener(() {
      final i = (_ctrl.offset / (_cardWidth + _gap)).round().clamp(0, widget.events.length - 1);
      if (i != _index) setState(() => _index = i);
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final events = widget.events;
    if (events.isEmpty) return EmptyState(message: context.tr('INF004'), icon: Icons.event_busy);
    return Column(children: [
      Expanded(
        child: ListView.separated(
          controller: _ctrl,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          scrollDirection: Axis.horizontal,
          itemCount: events.length,
          separatorBuilder: (_, __) => const SizedBox(width: _gap),
          itemBuilder: (_, i) => SizedBox(width: _cardWidth, child: _EventCard(event: events[i], index: i)),
        ),
      ),
      if (events.length > 1) ...[
        const SizedBox(height: 12),
        _Dots(count: events.length, index: _index),
      ],
    ]);
  }
}

class _EventCard extends StatelessWidget {
  const _EventCard({required this.event, required this.index});
  final EventItem event;
  final int index;

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    final e = event;
    // The design alternates seablue and dark BOOK buttons.
    final darkCta = index.isOdd;
    return GestureDetector(
      onTap: () => openEvent(context, e),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Stack(children: [
          NetImage(e.imageUrl, height: 191, width: 283, radius: AppRadius.m),
          PositionedDirectional(top: 12, end: 12, child: _FavButton(background: Colors.white.withValues(alpha: 0.2))),
        ]),
        const SizedBox(height: 12),
        _CategoryLine(category: e.category.l(lang), isNew: e.isNew),
        const SizedBox(height: 6),
        Text(e.title.l(lang),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppFonts.heading(20, color: AppColors.navy500, height: 1.2)),
        const SizedBox(height: 4),
        Text(_dateTime(e.startsAt, lang), style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        const Spacer(),
        Row(children: [
          Expanded(child: Text(e.price.l(lang), style: AppFonts.heading(12, color: AppColors.navy500))),
          _SmallButton(
            label: context.tr('home.book'),
            width: 96,
            background: darkCta ? AppColors.navy700 : AppColors.seablue300,
            foreground: darkCta ? Colors.white : AppColors.navy700,
            onTap: () => showMessage(context, 'common.comingSoon', kind: MessageKind.info), // BR09: booking is Phase 2
          ),
        ]),
      ]),
    );
  }
}

/// "Recommended to you" rows (fed by the CMS trending list).
class _RecommendedRow extends StatelessWidget {
  const _RecommendedRow({required this.event});
  final EventItem event;

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    final e = event;
    return InkWell(
      onTap: () => openEvent(context, e),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Stack(children: [
          NetImage(e.imageUrl, width: 135, height: 94, radius: AppRadius.m),
          if (e.isNew)
            PositionedDirectional(
              top: 8,
              start: 8,
              child: _NewTag(text: context.tr('home.new'), background: AppColors.surface, radius: AppRadius.xs),
            ),
        ]),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Text(e.title.l(lang),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppFonts.heading(16, color: AppColors.navy500, height: 1.25)),
              ),
              const SizedBox(width: 8),
              _FavButton(background: AppColors.navy500.withValues(alpha: 0.1), iconColor: AppColors.navy500),
            ]),
            _CategoryLine(category: e.category.l(lang)),
            const SizedBox(height: 4),
            // Trending exhibitions from the backend carry a date range (no time): show "Until <date>" once running.
            if (e.endsAt != null && e.startsAt.isBefore(DateTime.now()) && e.startsAt.hour == 0 && e.startsAt.minute == 0)
              Text(context.tr('content.explore.until', {'date': DateFormat('d MMM yyyy', lang).format(e.endsAt!)}),
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary))
            else ...[
              Text(DateFormat('EEE, d MMM', lang).format(e.startsAt),
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              if (e.startsAt.hour != 0 || e.startsAt.minute != 0)
                Text(DateFormat.jm(lang).format(e.startsAt),
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            ],
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: Text(e.price.l(lang), style: AppFonts.heading(12, color: AppColors.navy500))),
              _SmallButton(
                label: context.tr('home.book'),
                width: 64,
                height: 30,
                radius: AppRadius.xs,
                fontSize: 10,
                background: AppColors.seablue300,
                foreground: AppColors.navy700,
                onTap: () => showMessage(context, 'common.comingSoon', kind: MessageKind.info),
              ),
            ]),
          ]),
        ),
      ]),
    );
  }
}

/// "Discover more" cards on the angled Figma shape.
class _DiscoverCard extends StatelessWidget {
  const _DiscoverCard({required this.card});
  final DiscoverCard card;

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    final bg = Color(card.color);
    final onDark = bg.computeLuminance() < 0.4;
    final fg = onDark ? Colors.white : AppColors.navy700;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return _AngledCard(
      color: bg,
      onTap: () => _openLink(context, card.link),
      child: Row(children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 20, 8, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(card.label.l(lang), style: TextStyle(fontSize: 12, color: fg)),
              const SizedBox(height: 4),
              Text(card.title.l(lang),
                  maxLines: 2, overflow: TextOverflow.ellipsis, style: AppFonts.heading(20, color: fg, height: 1.2)),
              const Spacer(),
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: (onDark ? Colors.white : AppColors.navy500).withValues(alpha: 0.1),
                ),
                alignment: Alignment.center,
                // The Figma arrow points left (RTL "forward"); mirror it in LTR.
                child: Transform.flip(flipX: !rtl, child: SvgIcon('ic_arrow', size: 24, color: fg)),
              ),
            ]),
          ),
        ),
        NetImage(card.imageUrl, width: 150, height: 161, radius: AppRadius.m),
      ]),
    );
  }
}

// ---------------------------------------------------------------------------
// Small building blocks
// ---------------------------------------------------------------------------

/// 343x161 card drawn on the slightly skewed Figma shape.
class _AngledCard extends StatelessWidget {
  const _AngledCard({required this.color, required this.child, this.onTap});
  final Color color;
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: SizedBox(
          height: 161,
          child: Stack(children: [
            Positioned.fill(
              child: SvgPicture.asset(
                '$figmaAsset/promo_shape.svg',
                fit: BoxFit.fill,
                colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
              ),
            ),
            Positioned.fill(child: ClipRRect(borderRadius: BorderRadius.circular(AppRadius.m), child: child)),
          ]),
        ),
      );
}

class _SmallButton extends StatelessWidget {
  const _SmallButton({
    required this.label,
    required this.background,
    required this.foreground,
    required this.onTap,
    this.width,
    this.height = 40,
    this.radius = AppRadius.s,
    this.fontSize = 12,
  });
  final String label;
  final Color background;
  final Color foreground;
  final VoidCallback onTap;
  final double? width;
  final double height;
  final double radius;
  final double fontSize;

  @override
  Widget build(BuildContext context) => Material(
        color: background,
        borderRadius: BorderRadius.circular(radius),
        child: InkWell(
          borderRadius: BorderRadius.circular(radius),
          onTap: onTap,
          child: Container(
            width: width,
            height: height,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.center,
            child: Text(label.toUpperCase(),
                maxLines: 1, style: AppFonts.heading(fontSize, color: foreground).copyWith(letterSpacing: 0.3)),
          ),
        ),
      );
}

class _FavButton extends StatelessWidget {
  const _FavButton({required this.background, this.iconColor = Colors.white});
  final Color background;
  final Color iconColor;

  @override
  Widget build(BuildContext context) => Material(
        color: background,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          // BR09: favourites are out of Phase 1 scope.
          onTap: () => showMessage(context, 'common.comingSoon', kind: MessageKind.info),
          child: SizedBox(width: tapSize(context), height: tapSize(context), child: Center(child: SvgIcon('ic_favorite', color: iconColor))),
        ),
      );
}

class _CategoryLine extends StatelessWidget {
  const _CategoryLine({required this.category, this.isNew = false});
  final String category;
  final bool isNew;

  @override
  Widget build(BuildContext context) => Row(children: [
        // Backend events have no category yet: no dot and no label then.
        if (category.isNotEmpty) ...[
          Container(
              width: 6, height: 6, decoration: const BoxDecoration(color: AppColors.seablue400, shape: BoxShape.circle)),
          const SizedBox(width: 6),
        ],
        Expanded(
          child: Text(category,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.navy500)),
        ),
        if (isNew) ...[const SizedBox(width: 8), _NewTag(text: context.tr('home.new'))],
      ]);
}

class _NewTag extends StatelessWidget {
  const _NewTag({required this.text, this.background = AppColors.navyTint, this.radius = AppRadius.xxs});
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

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.index, this.onDark = false});
  final int count;
  final int index;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final on = onDark ? Colors.white : AppColors.navy500;
    return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      for (var i = 0; i < count; i++)
        AnimatedContainer(
          duration: motion(context, const Duration(milliseconds: 200)),
          margin: const EdgeInsets.symmetric(horizontal: 3),
          width: i == index ? 16 : 6,
          height: 6,
          decoration: BoxDecoration(
            color: i == index ? on : on.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(3),
          ),
        ),
    ]);
  }
}

String _dateTime(DateTime d, String lang) =>
    '${DateFormat('EEE, d MMM', lang).format(d)} • ${DateFormat.jm(lang).format(d)}';

/// CMS links are in-app routes; external URLs are a TODO (url_launcher).
void _openLink(BuildContext context, String link) {
  const tabs = [Routes.home, Routes.portfolio, Routes.explore, Routes.map, Routes.tickets];
  if (tabs.contains(link)) {
    context.go(link);
  } else if (link.startsWith('/')) {
    context.push(link);
  }
}
