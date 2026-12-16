import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../core/l10n/app_localizations.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../data/models/content_models.dart';

/// "5 Dec 2025 • 11:00 AM - 6:00 PM" (Figma event cards).
String eventWhen(EventItem e, String lang) {
  final date = DateFormat('d MMM yyyy', lang).format(e.startsAt);
  final t = DateFormat.jm(lang);
  final time = e.endsAt == null ? t.format(e.startsAt) : '${t.format(e.startsAt)} - ${t.format(e.endsAt!)}';
  return '$date • $time';
}

void openEvent(BuildContext context, EventItem e) => context.push(Routes.event, extra: e);

/// Booking and favourites are Phase 2 (BR09).
void comingSoon(BuildContext context) => showMessage(context, 'common.comingSoon', kind: MessageKind.info);

/// Full-width event card from the Figma "What's on" list.
class EventListCard extends StatelessWidget {
  const EventListCard({super.key, required this.event});
  final EventItem event;

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    final e = event;
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.m),
      onTap: () => openEvent(context, e),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AspectRatio(
          aspectRatio: 343 / 230,
          child: Stack(fit: StackFit.expand, children: [
            NetImage(e.imageUrl, radius: AppRadius.m),
            const PositionedDirectional(top: 12, end: 12, child: FavCircle(onDark: true)),
          ]),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: EventCategory(text: e.category.l(lang))),
          if (e.isNew) NewTag(text: context.tr('home.new')),
        ]),
        const SizedBox(height: 4),
        Text(e.title.l(lang), style: AppFonts.heading(24, color: AppColors.navy500, height: 1.25)),
        const SizedBox(height: 6),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(eventWhen(e, lang), style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
              const SizedBox(height: 4),
              Text(
                e.sessions != null && e.sessions! > 1
                    ? '${e.price.l(lang)} • ${context.tr('content.event.sessions', {'n': '${e.sessions}'})}'
                    : e.price.l(lang),
                style: AppFonts.heading(14, color: AppColors.navy500),
              ),
            ]),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 128,
            child: FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(128, 52)),
              onPressed: () => comingSoon(context),
              child: Text(context.tr('home.book').toUpperCase()),
            ),
          ),
        ]),
      ]),
    );
  }
}

class EventCategory extends StatelessWidget {
  const EventCategory({super.key, required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => text.isEmpty ? const SizedBox.shrink() : Row(children: [
        Container(
            width: 6, height: 6, decoration: const BoxDecoration(color: AppColors.seablue400, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Flexible(
          child: Text(text,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.navy500)),
        ),
      ]);
}

class NewTag extends StatelessWidget {
  const NewTag({super.key, required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        height: 22,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(color: AppColors.navyTint, borderRadius: BorderRadius.circular(AppRadius.xxs)),
        child: Text(text.toUpperCase(), style: AppFonts.heading(11, color: AppColors.navy500)),
      );
}

class FavCircle extends StatelessWidget {
  const FavCircle({super.key, this.onDark = false});
  final bool onDark;

  @override
  Widget build(BuildContext context) => Material(
        color: onDark ? Colors.white.withValues(alpha: 0.2) : AppColors.navy500.withValues(alpha: 0.1),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => comingSoon(context),
          child: SizedBox(
            width: tapSize(context),
            height: tapSize(context),
            child: Center(child: SvgIcon('ic_favorite', color: onDark ? Colors.white : AppColors.navy500)),
          ),
        ),
      );
}
