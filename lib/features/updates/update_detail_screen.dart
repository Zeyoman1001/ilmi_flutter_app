import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/providers.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../data/models/content_models.dart';
import 'updates_screen.dart';

final _updateProvider = FutureProvider.autoDispose.family<UpdateItem, String>(
    (ref, id) => ref.watch(contentRepositoryProvider).update(id));

/// UC010 Update details with share (BR: copy link) and CTA.
class UpdateDetailScreen extends ConsumerWidget {
  const UpdateDetailScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(_updateProvider(id));
    final lang = context.lang;
    return Scaffold(
      body: AsyncView<UpdateItem>(
        value: value,
        onRetry: () => ref.invalidate(_updateProvider(id)),
        data: (u) => CustomScrollView(slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 240,
            flexibleSpace: FlexibleSpaceBar(background: NetImage(u.imageUrl, width: double.infinity)),
            actions: [
              IconButton(
                tooltip: context.tr('updates.share'),
                icon: const Icon(Icons.share_outlined),
                onPressed: () => _share(context, u),
              ),
            ],
          ),
          SliverPadding(
            padding: const EdgeInsets.all(20),
            sliver: SliverList.list(children: [
              Wrap(spacing: 6, children: [
                Tag(context.tr(updateTypeKey(u.type))),
                Tag(u.category.l(lang), color: AppColors.background, textColor: AppColors.textSecondary),
              ]),
              const SizedBox(height: 12),
              Text(u.title.l(lang), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(context.tr('updates.published', {'date': DateFormat.yMMMMd(lang).format(u.publishedAt)}),
                  style: const TextStyle(color: AppColors.textHint, fontSize: 12)),
              const SizedBox(height: 16),
              Text(u.body.l(lang), style: const TextStyle(height: 1.6)),
            ]),
          ),
        ]),
      ),
      bottomNavigationBar: value.valueOrNull == null
          ? null
          : BottomAction(
              child: FilledButton(
                onPressed: () {
                  final link = value.value!.cta?.link ?? Routes.explore;
                  // TODO: url_launcher for external CTAs.
                  if (link.startsWith('/')) context.go(link);
                },
                child: Text(value.value!.cta?.label.l(lang) ?? context.tr('updates.planVisit')),
              ),
            ),
    );
  }

  void _share(BuildContext context, UpdateItem u) {
    final url = u.shareUrl ?? 'https://ilmi.sa/updates/${u.id}';
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(ctx.tr('updates.shareTitle'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            // TODO: add share_plus for the native share sheet (WhatsApp, X, ...).
            ListTile(
              leading: const Icon(Icons.link),
              title: Text(ctx.tr('updates.copyLink')),
              subtitle: Text(url, maxLines: 1, overflow: TextOverflow.ellipsis),
              onTap: () async {
                await Clipboard.setData(ClipboardData(text: url));
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  showMessage(context, 'updates.linkCopied', kind: MessageKind.info);
                }
              },
            ),
          ]),
        ),
      ),
    );
  }
}
