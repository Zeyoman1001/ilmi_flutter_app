import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../core/l10n/app_localizations.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../data/models/content_models.dart';
import '../explore/content_widgets.dart';
import 'event_widgets.dart';

final _monthEventsProvider = FutureProvider.autoDispose<List<EventItem>>(
    (ref) => ref.watch(contentRepositoryProvider).whatsOn(EventPeriod.thisMonth));

/// Figma "What's on" list: search, type chips, a day strip and event cards.
/// Filtering is done on the month's events (CMS What's on feed).
class WhatsOnScreen extends ConsumerStatefulWidget {
  const WhatsOnScreen({super.key});
  @override
  ConsumerState<WhatsOnScreen> createState() => _WhatsOnScreenState();
}

class _WhatsOnScreenState extends ConsumerState<WhatsOnScreen> {
  String _search = '';
  String? _type; // category EN text; null = all types
  DateTime? _day; // null = every upcoming day

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    final value = ref.watch(_monthEventsProvider);
    final all = value.value ?? const <EventItem>[];
    final types = {for (final e in all) if (!e.category.isEmpty) e.category.en: e.category};
    final eventDays = {for (final e in all) _dateOnly(e.startsAt)};
    final q = _search.trim().toLowerCase();
    final list = all.where((e) {
      if (_type != null && e.category.en != _type) return false;
      if (_day != null && _dateOnly(e.startsAt) != _day) return false;
      if (q.isNotEmpty && !e.title.en.toLowerCase().contains(q) && !e.title.ar.contains(q)) return false;
      return true;
    }).toList();
    final today = _dateOnly(DateTime.now());

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: RefreshIndicator(
          onRefresh: () => ref.refresh(_monthEventsProvider.future),
          child: CustomScrollView(slivers: [
            SliverToBoxAdapter(
              child: ColoredBox(
                color: AppColors.background,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 12, 16, 0),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Row(children: [
                        ContentBackButton(background: AppColors.navy500.withValues(alpha: 0.08)),
                        Expanded(
                          child: Text(context.tr('content.wo.title').toUpperCase(),
                              textAlign: TextAlign.center, style: AppFonts.heading(16, color: AppColors.navy500)),
                        ),
                        const SizedBox(width: 40),
                      ]),
                      const SizedBox(height: 16),
                      TextField(
                        textInputAction: TextInputAction.search,
                        onChanged: (v) => setState(() => _search = v),
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.search, color: AppColors.navy500),
                          hintText: context.tr('content.wo.search'),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ]),
                  ),
                  SizedBox(
                    height: 44,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      children: [
                        _TypeChip(
                            label: context.tr('content.wo.allTypes'),
                            selected: _type == null,
                            onTap: () => setState(() => _type = null)),
                        for (final t in types.entries)
                          _TypeChip(
                              label: t.value.l(lang),
                              selected: _type == t.key,
                              onTap: () => setState(() => _type = t.key)),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
                    child: Row(children: [
                      Expanded(
                        child: Text(DateFormat.yMMMM(lang).format(_day ?? today),
                            style: AppFonts.heading(18, color: AppColors.navy700)),
                      ),
                      InkWell(
                        onTap: () => setState(() => _day = _day == today ? null : today),
                        child: Text(context.tr('home.today').toUpperCase(),
                            style: AppFonts.heading(12, color: AppColors.navy500)
                                .copyWith(decoration: TextDecoration.underline, decorationColor: AppColors.navy500)),
                      ),
                    ]),
                  ),
                  SizedBox(
                    height: 86,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      itemCount: 31,
                      itemBuilder: (_, i) {
                        final d = today.add(Duration(days: i));
                        return _DayCell(
                          day: d,
                          selected: _day == d,
                          hasEvents: eventDays.contains(d),
                          onTap: () => setState(() => _day = _day == d ? null : d),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  const AngledEdge(color: AppColors.surface),
                ]),
              ),
            ),
            ...value.when(
              loading: () =>
                  [const SliverFillRemaining(hasScrollBody: false, child: Center(child: CircularProgressIndicator()))],
              error: (_, __) => [
                SliverToBoxAdapter(
                  child: EmptyState(
                    message: context.tr('INF005'),
                    action: OutlinedButton(
                        onPressed: () => ref.invalidate(_monthEventsProvider), child: Text(context.tr('common.retry'))),
                  ),
                ),
              ],
              data: (_) => [
                if (list.isEmpty)
                  SliverToBoxAdapter(child: EmptyState(message: context.tr('INF004'), icon: Icons.event_busy))
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                    sliver: SliverList.separated(
                      itemCount: list.length,
                      separatorBuilder: (_, __) => const ContentDivider(height: 49),
                      itemBuilder: (_, i) => EventListCard(event: list[i]),
                    ),
                  ),
              ],
            ),
          ]),
        ),
      ),
    );
  }
}

class _TypeChip extends StatelessWidget {
  const _TypeChip({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsetsDirectional.only(end: 8),
        child: ChoiceChip(
          label: Text(label),
          labelStyle: AppFonts.heading(14, color: selected ? AppColors.navy700 : AppColors.navy500),
          selected: selected,
          onSelected: (_) => onTap(),
        ),
      );
}

/// Weekday + date cell of the day strip; dots mark days with events.
class _DayCell extends StatelessWidget {
  const _DayCell({required this.day, required this.selected, required this.hasEvents, required this.onTap});
  final DateTime day;
  final bool selected;
  final bool hasEvents;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.s),
        onTap: onTap,
        child: Container(
          width: 52,
          decoration: BoxDecoration(
            color: selected ? AppColors.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.s),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(DateFormat.E(lang).format(day).toUpperCase(),
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            const SizedBox(height: 6),
            Text('${day.day}', style: AppFonts.heading(20, color: AppColors.navy500)),
            const SizedBox(height: 6),
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: hasEvents ? AppColors.seablue400 : Colors.transparent,
                shape: BoxShape.circle,
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
