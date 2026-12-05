import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../data/models/content_models.dart';

final _exhibitionProvider = FutureProvider.autoDispose.family<Exhibition, String>(
    (ref, id) => ref.watch(contentRepositoryProvider).exhibition(id));

/// UC018 Exhibition details.
class ExhibitionDetailScreen extends ConsumerWidget {
  const ExhibitionDetailScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = context.lang;
    return Scaffold(
      body: AsyncView<Exhibition>(
        value: ref.watch(_exhibitionProvider(id)),
        onRetry: () => ref.invalidate(_exhibitionProvider(id)),
        data: (x) {
          final df = DateFormat.yMMMd(lang);
          return CustomScrollView(slivers: [
            SliverAppBar(
              pinned: true,
              expandedHeight: 260,
              flexibleSpace: FlexibleSpaceBar(
                background: Stack(fit: StackFit.expand, children: [
                  NetImage(x.imageUrl, width: double.infinity),
                  // TODO: play x.videoUrl (video_player) when the CMS provides one.
                  if (x.videoUrl != null)
                    const Center(child: Icon(Icons.play_circle_fill, size: 64, color: Colors.white)),
                ]),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.all(20),
              sliver: SliverList.list(children: [
                Wrap(spacing: 6, children: [
                  Tag(context.tr('explore.exhibition')),
                  Tag(x.wing.l(lang), color: AppColors.background, textColor: AppColors.textSecondary),
                ]),
                const SizedBox(height: 12),
                Text(x.title.l(lang), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Text(x.brief.l(lang), style: const TextStyle(color: AppColors.textSecondary, height: 1.5)),
                const SizedBox(height: 20),
                SectionCard(
                  child: Column(children: [
                    InfoRow(label: context.tr('explore.location'), value: x.location.l(lang), locked: false),
                    InfoRow(label: context.tr('explore.price'), value: x.price.l(lang), locked: false),
                    InfoRow(label: context.tr('explore.audience'), value: x.audience.l(lang), locked: false),
                    InfoRow(label: context.tr('explore.duration'), value: x.duration.l(lang), locked: false),
                    InfoRow(
                      label: context.tr('explore.availability'),
                      value: '${df.format(x.availableFrom)} – ${df.format(x.availableTo)}',
                      locked: false,
                      last: true,
                    ),
                  ]),
                ),
                if (x.disclaimer != null && !x.disclaimer!.isEmpty) ...[
                  const SizedBox(height: 16),
                  SectionCard(
                    icon: Icons.info_outline,
                    title: context.tr('explore.disclaimer'),
                    child: Text(x.disclaimer!.l(lang), style: const TextStyle(color: AppColors.textSecondary)),
                  ),
                ],
              ]),
            ),
          ]);
        },
      ),
      bottomNavigationBar: BottomAction(
        child: OutlinedButton.icon(
          icon: const Icon(Icons.picture_as_pdf_outlined),
          label: Text(context.tr('explore.export')),
          // TODO: generate the PDF (pdf + printing packages) or download it from the CMS.
          onPressed: () => showMessage(context, 'common.comingSoon', kind: MessageKind.info),
        ),
      ),
    );
  }
}
