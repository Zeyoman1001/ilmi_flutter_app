import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../core/l10n/app_localizations.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../data/models/content_models.dart';
import 'content_widgets.dart';

final _exhibitionProvider = FutureProvider.autoDispose.family<Exhibition, String>(
    (ref, id) => ref.watch(contentRepositoryProvider).exhibition(id));

/// UC018 Exhibition details. Figma: "Exhibits details" (8407:33553).
class ExhibitionDetailScreen extends ConsumerWidget {
  const ExhibitionDetailScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(_exhibitionProvider(id));
    final exportButton = BottomAction(
      child: OutlinedButton.icon(
        icon: const Icon(Icons.picture_as_pdf_outlined),
        label: Text(context.tr('explore.export').toUpperCase()),
        // TODO: generate the PDF (pdf + printing packages) or download it from the CMS.
        onPressed: () => showMessage(context, 'common.comingSoon', kind: MessageKind.info),
      ),
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: value.hasValue
          ? _Body(x: value.value!, bottom: exportButton)
          : Scaffold(
              appBar: AppBar(leading: const Padding(padding: EdgeInsets.all(8), child: ContentBackButton())),
              body: AsyncView<Exhibition>(
                value: value,
                onRetry: () => ref.invalidate(_exhibitionProvider(id)),
                data: (_) => const SizedBox(),
              ),
              bottomNavigationBar: exportButton,
            ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.x, required this.bottom});
  final Exhibition x;
  final Widget bottom;

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    final df = DateFormat('d MMM', lang);
    final dfYear = DateFormat('d MMM yyyy', lang);
    final from = x.availableFrom, to = x.availableTo;
    final dates = from != null && to != null
        ? '${(from.year == to.year ? df : dfYear).format(from)} – ${dfYear.format(to)}'
        : from != null
            ? dfYear.format(from)
            : to != null
                ? context.tr('content.explore.until', {'date': dfYear.format(to)})
                : '-';
    const body = TextStyle(fontSize: 16, height: 1.5, color: AppColors.textSecondary);

    return ContentDetailScaffold(
      bottom: bottom,
      hero: Stack(fit: StackFit.expand, children: [
        NetImage(x.imageUrl, width: double.infinity),
        // TODO: play x.videoUrl (video_player) when the CMS provides one.
        if (x.videoUrl != null)
          const Center(child: Icon(Icons.play_circle_fill, size: 64, color: Colors.white)),
      ]),
      children: [
        Text(x.title.l(lang), style: AppFonts.heading(24, height: 1.17)),
        const SizedBox(height: 8),
        CategoryLine(
          text: x.wing.l(lang),
          tag: x.isTrending ? context.tr('content.explore.trending') : null,
        ),
        const ContentDivider(),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: InfoColumn(
              icon: const Icon(Icons.calendar_today_outlined, size: 22, color: AppColors.navy500),
              label: context.tr('content.explore.date'),
              value: dates,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: InfoColumn(
              icon: const SvgIcon('ic_clock', size: 24, color: AppColors.navy500),
              label: context.tr('explore.duration'),
              value: x.duration.l(lang),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: InfoColumn(
              icon: const Icon(Icons.confirmation_number_outlined, size: 22, color: AppColors.navy500),
              label: context.tr('explore.price'),
              value: x.price.l(lang),
            ),
          ),
        ]),
        const ContentDivider(),
        // Location row (the design's map button is not wired: no per-exhibit map data).
        LocationRow(imageUrl: x.imageUrl, location: x.location.l(lang)),
        const ContentDivider(),
        Text(x.brief.l(lang), style: body),
        const SizedBox(height: 24),
        Divider(height: 1, thickness: 1, color: AppColors.iconDisabled.withValues(alpha: 0.4)),
        ContentExpandable(
          title: context.tr('explore.audience'),
          initiallyExpanded: true,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(x.audience.l(lang), style: body),
            if (x.minAge != null) ...[
              const SizedBox(height: 8),
              ContentTag(context.tr('content.explore.agesLabel', {'n': '${x.minAge}'})),
            ],
          ]),
        ),
        ContentExpandable(
          title: context.tr('explore.availability'),
          child: Text(dates, style: body),
        ),
        if (x.disclaimer != null && !x.disclaimer!.isEmpty)
          ContentExpandable(
            title: context.tr('explore.disclaimer'),
            child: Text(x.disclaimer!.l(lang), style: body),
          ),
      ],
    );
  }
}
