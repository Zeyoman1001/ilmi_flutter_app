import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../data/models/content_models.dart';
import '../explore/content_widgets.dart';
import 'event_widgets.dart';

/// Figma "event details": hero, title + category, date / time / price,
/// location, description, tags, accessibility and about, and a pinned
/// BOOK TICKET button (booking is Phase 2, BR09).
class EventDetailScreen extends StatelessWidget {
  const EventDetailScreen({super.key, required this.event});
  final EventItem event;

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    final e = event;
    final t = DateFormat.jm(lang);
    final time = e.endsAt == null ? t.format(e.startsAt) : '${t.format(e.startsAt)} - ${t.format(e.endsAt!)}';
    // "180 SAR" -> value "180", label "SAR" (as in the design); free text stays whole.
    final price = e.price.l(lang);
    final cut = price.indexOf(' ');
    final priceValue = cut > 0 ? price.substring(0, cut) : price;
    final priceLabel = cut > 0 ? price.substring(cut + 1) : '';
    const body = TextStyle(fontSize: 16, height: 1.5, color: AppColors.textSecondary);
    final heroBtn = ContentDetailScaffold.heroButtonColor;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: ContentDetailScaffold(
        hero: NetImage(e.imageUrl, width: double.infinity),
        actions: [
          RoundIconButton(
            tooltip: context.tr('common.share'),
            icon: Icons.share_outlined,
            background: heroBtn,
            foreground: Colors.white,
            onTap: () => comingSoon(context),
          ),
          RoundIconButton(
            tooltip: 'Favourite',
            background: heroBtn,
            onTap: () => comingSoon(context),
            child: const SvgIcon('ic_favorite'),
          ),
        ],
        bottom: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(48, 8, 48, 12),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
              icon: const SvgIcon('ic_cart', size: 22, color: AppColors.navy700),
              label: Text(context.tr('content.event.bookTicket', {'price': price}).toUpperCase()),
              onPressed: () => comingSoon(context),
            ),
          ),
        ),
        children: [
          Text(e.title.l(lang), style: AppFonts.heading(28, color: AppColors.navy500, height: 1.2)),
          const SizedBox(height: 8),
          EventCategory(text: e.category.l(lang)),
          const ContentDivider(),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: InfoColumn(
                icon: const Icon(Icons.calendar_month, size: 28, color: AppColors.navy500),
                value: DateFormat('d MMM', lang).format(e.startsAt),
                label: DateFormat.y(lang).format(e.startsAt),
              ),
            ),
            Expanded(
              flex: 2,
              child: InfoColumn(
                icon: const Icon(Icons.watch_later, size: 28, color: AppColors.navy500),
                value: time,
                label: e.sessions != null && e.sessions! > 1
                    ? context.tr('content.event.sessions', {'n': '${e.sessions}'})
                    : '',
              ),
            ),
            Expanded(
              child: InfoColumn(
                icon: const Icon(Icons.local_activity, size: 28, color: AppColors.navy500),
                value: priceValue,
                label: priceLabel,
              ),
            ),
          ]),
          if (e.location != null) ...[
            const ContentDivider(),
            LocationRow(imageUrl: e.imageUrl, location: e.location!.l(lang)),
          ],
          if (e.description != null) ...[
            const ContentDivider(),
            Text(e.description!.l(lang), style: body),
          ],
          if (e.tags.isNotEmpty) ...[
            const SizedBox(height: 16),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final tag in e.tags)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(tag.l(lang), style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
                ),
            ]),
          ],
          const SizedBox(height: 24),
          Divider(height: 1, thickness: 1, color: AppColors.iconDisabled.withValues(alpha: 0.4)),
          ContentExpandable(
            title: context.tr('content.event.accessibility'),
            child: Text(context.tr('content.event.accessibilityBody'), style: body),
          ),
          ContentExpandable(
            title: context.tr('content.event.about'),
            child: Text('${e.title.l(lang)}\n${eventWhen(e, lang)}', style: body),
          ),
        ],
      ),
    );
  }
}
