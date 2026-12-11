import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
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
import 'updates_screen.dart';

final _updateProvider = FutureProvider.autoDispose.family<UpdateItem, String>(
    (ref, id) => ref.watch(contentRepositoryProvider).update(id));

/// UC010 Update details with share (BR: copy link) and CTA.
/// Layout follows the Figma "Exhibits details" pattern (hero image, angled
/// white sheet, title + category line, info row, description).
class UpdateDetailScreen extends ConsumerWidget {
  const UpdateDetailScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(_updateProvider(id));
    final lang = context.lang;
    final u = value.valueOrNull;
    if (u == null) {
      return Scaffold(
        appBar: AppBar(leading: const Padding(padding: EdgeInsets.all(8), child: ContentBackButton())),
        body: AsyncView<UpdateItem>(
          value: value,
          onRetry: () => ref.invalidate(_updateProvider(id)),
          data: (_) => const SizedBox(),
        ),
      );
    }
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: ContentDetailScaffold(
        hero: NetImage(u.imageUrl, width: double.infinity),
        actions: [
          RoundIconButton(
            tooltip: context.tr('updates.share'),
            icon: Icons.share_outlined,
            onTap: () => _share(context, u),
          ),
        ],
        bottom: BottomAction(
          child: FilledButton(
            onPressed: () {
              final link = u.cta?.link ?? Routes.explore;
              // TODO: url_launcher for external CTAs.
              if (link.startsWith('/')) context.go(link);
            },
            child: Text((u.cta?.label.l(lang) ?? context.tr('updates.planVisit')).toUpperCase()),
          ),
        ),
        children: [
          Text(u.title.l(lang), style: AppFonts.heading(24, height: 1.17)),
          const SizedBox(height: 8),
          CategoryLine(text: u.category.l(lang), tag: context.tr(updateTypeKey(u.type))),
          const ContentDivider(),
          Row(children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: AppColors.navy500.withValues(alpha: 0.1), shape: BoxShape.circle),
              alignment: Alignment.center,
              child: const Icon(Icons.calendar_today_outlined, size: 20, color: AppColors.navy500),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(context.tr('content.updates.date'), style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                Text(DateFormat.yMMMMd(lang).format(u.publishedAt), style: AppFonts.heading(14, color: AppColors.navy500)),
              ]),
            ),
          ]),
          const ContentDivider(),
          Text(u.brief.l(lang), style: AppFonts.heading(16, color: AppColors.navy700, height: 1.5)),
          const SizedBox(height: 12),
          Text(u.body.l(lang), style: const TextStyle(fontSize: 16, height: 1.5, color: AppColors.textSecondary)),
        ],
      ),
    );
  }

  void _share(BuildContext context, UpdateItem u) {
    final url = u.shareUrl ?? 'https://ilmi.sa/updates/${u.id}';
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(ctx.tr('updates.shareTitle'), style: AppFonts.heading(24, height: 1.33)),
            const SizedBox(height: 16),
            // TODO: add share_plus for the native share sheet (WhatsApp, X, ...).
            Material(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(AppRadius.s),
              child: ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.s)),
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: AppColors.navy500.withValues(alpha: 0.1), shape: BoxShape.circle),
                  alignment: Alignment.center,
                  child: const Icon(Icons.link, color: AppColors.navy500, size: 20),
                ),
                title: Text(ctx.tr('updates.copyLink'), style: AppFonts.heading(16, color: AppColors.navy700)),
                subtitle: Text(url,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                onTap: () async {
                  await Clipboard.setData(ClipboardData(text: url));
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                    if (context.mounted) showMessage(context, 'updates.linkCopied', kind: MessageKind.info);
                  }
                },
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
