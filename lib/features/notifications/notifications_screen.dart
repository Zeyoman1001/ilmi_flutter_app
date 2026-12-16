import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../core/l10n/app_localizations.dart';
import '../../core/providers.dart';
import '../../core/state/settings_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../data/models/notification_models.dart';
import '../contact/support_widgets.dart';

final notificationsProvider =
    FutureProvider.autoDispose<List<AppNotification>>((ref) => ref.watch(notificationRepositoryProvider).list());

final unreadCountProvider = Provider.autoDispose<int>(
    (ref) => ref.watch(notificationsProvider).valueOrNull?.where((n) => !n.isRead).length ?? 0);

/// UC020 Notifications center ("Notification list v1" frames in Figma).
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  Future<void> _run(BuildContext context, WidgetRef ref, Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
    ref.invalidate(notificationsProvider);
  }

  Future<void> _open(BuildContext context, WidgetRef ref, AppNotification n) async {
    final repo = ref.read(notificationRepositoryProvider);
    if (!n.isRead) await _run(context, ref, () => repo.markRead(n.id));
    if (!context.mounted) return;
    showSupportSheet<void>(
      context,
      title: n.titleIn(context.tr),
      body: (ctx) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(DateFormat.yMMMd(ctx.lang).add_jm().format(n.createdAt),
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        const SizedBox(height: 12),
        Text(n.bodyIn(ctx.tr), style: const TextStyle(fontSize: 16, color: AppColors.navy700, height: 1.5)),
      ]),
      footer: (ctx) => [
        SupportSheetButton(label: ctx.tr('common.close'), onPressed: () => Navigator.pop(ctx)),
      ],
    );
  }

  /// "dots" menu: mark as read / delete.
  Future<void> _menu(BuildContext context, WidgetRef ref, AppNotification n) async {
    final repo = ref.read(notificationRepositoryProvider);
    final action = await showSupportSheet<String>(
      context,
      title: context.tr('support.notif.options'),
      body: (ctx) => Column(children: [
        if (!n.isRead)
          _MenuTile(
            icon: Icons.mark_email_read_outlined,
            label: ctx.tr('support.notif.markRead'),
            onTap: () => Navigator.pop(ctx, 'read'),
          ),
        _MenuTile(
          icon: Icons.delete_outline,
          label: ctx.tr('common.delete'),
          color: AppColors.danger,
          onTap: () => Navigator.pop(ctx, 'delete'),
        ),
      ]),
    );
    if (!context.mounted) return;
    if (action == 'read') {
      await _run(context, ref, () => repo.markRead(n.id));
    } else if (action == 'delete') {
      final ok = await showSupportSheet<bool>(
        context,
        title: context.tr('support.notif.deleteTitle'),
        body: (ctx) => Text(ctx.tr('support.notif.deleteBody'),
            style: const TextStyle(fontSize: 16, color: AppColors.textSecondary)),
        footer: (ctx) => [
          SupportSheetButton(label: ctx.tr('common.delete'), dark: true, onPressed: () => Navigator.pop(ctx, true)),
          SupportSheetButton(
              label: ctx.tr('common.cancel'), outlined: true, onPressed: () => Navigator.pop(ctx, false)),
        ],
      );
      if (ok == true && context.mounted) await _run(context, ref, () => repo.delete(n.id));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Motor impaired mode (UC001): no swipe-only action; delete is in the row menu.
    final noSwipe = ref.watch(settingsControllerProvider).accessibility.largeTargets;
    final repo = ref.read(notificationRepositoryProvider);
    final value = ref.watch(notificationsProvider);
    final hasRead = value.valueOrNull?.any((n) => n.isRead) ?? false;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: Column(children: [
          SupportHeader(
            title: context.tr('notifications.title'),
            actions: [
              if (hasRead)
                SupportHeaderLink(
                  label: context.tr('notifications.clearAll'),
                  onTap: () => _run(context, ref, repo.clearAll),
                ),
            ],
          ),
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              removeTop: true,
              child: RefreshIndicator(
                onRefresh: () async => ref.refresh(notificationsProvider.future),
                child: AsyncView<List<AppNotification>>(
                  value: value,
                  onRetry: () => ref.invalidate(notificationsProvider),
                  data: (list) => list.isEmpty
                      ? ListView(children: const [_Empty()])
                      : ListView(
                          padding: EdgeInsets.fromLTRB(16, 0, 16, 24 + MediaQuery.paddingOf(context).bottom),
                          children: [
                            for (final g in _group(list)) ...[
                              Padding(
                                padding: const EdgeInsets.only(top: 8, bottom: 16),
                                child: Text(context.tr(g.$1), style: AppFonts.heading(14, color: AppColors.navy500)),
                              ),
                              for (final n in g.$2)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 16),
                                  child: Dismissible(
                                    key: ValueKey(n.id),
                                    direction: noSwipe ? DismissDirection.none : DismissDirection.endToStart,
                                    background: Container(
                                      decoration: BoxDecoration(
                                        color: AppColors.danger,
                                        borderRadius: BorderRadius.circular(AppRadius.m),
                                      ),
                                      alignment: AlignmentDirectional.centerEnd,
                                      padding: const EdgeInsetsDirectional.only(end: 20),
                                      child: const Icon(Icons.delete_outline, color: Colors.white),
                                    ),
                                    onDismissed: (_) => _run(context, ref, () => repo.delete(n.id)),
                                    child: _NotificationRow(
                                      n: n,
                                      onTap: () => _open(context, ref, n),
                                      onMenu: () => _menu(context, ref, n),
                                    ),
                                  ),
                                ),
                            ],
                          ],
                        ),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Splits the list into Today / Last 7 days / Earlier, keeping the order.
List<(String, List<AppNotification>)> _group(List<AppNotification> list) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final weekAgo = today.subtract(const Duration(days: 7));
  final groups = <String, List<AppNotification>>{
    'home.today': [],
    'support.notif.last7Days': [],
    'support.notif.earlier': [],
  };
  for (final n in list) {
    final key = !n.createdAt.isBefore(today)
        ? 'home.today'
        : !n.createdAt.isBefore(weekAgo)
            ? 'support.notif.last7Days'
            : 'support.notif.earlier';
    groups[key]!.add(n);
  }
  return [
    for (final e in groups.entries)
      if (e.value.isNotEmpty) (e.key, e.value)
  ];
}

class _NotificationRow extends StatelessWidget {
  const _NotificationRow({required this.n, required this.onTap, required this.onMenu});
  final AppNotification n;
  final VoidCallback onTap;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    final now = DateTime.now();
    final sameDay = n.createdAt.year == now.year && n.createdAt.month == now.month && n.createdAt.day == now.day;
    final time = sameDay ? DateFormat.jm(lang).format(n.createdAt) : DateFormat('d MMM', lang).format(n.createdAt);
    return Material(
      color: n.isRead ? AppColors.surface : AppColors.primaryLight,
      borderRadius: BorderRadius.circular(AppRadius.m),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.m),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Row(children: [
            // "event thumb": the model has no image, so show the bell tile.
            Container(
              width: 101,
              height: 68,
              decoration: BoxDecoration(
                color: n.isRead ? AppColors.navyTint : AppColors.seablue100,
                borderRadius: BorderRadius.circular(AppRadius.s),
              ),
              child: Icon(Icons.notifications_outlined,
                  size: 32, color: n.isRead ? AppColors.iconSecondary : AppColors.navy500),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  if (!n.isRead) ...[
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(color: AppColors.seablue400, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 4),
                  ],
                  Expanded(
                    child: Text(
                      n.titleIn(context.tr),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: n.isRead
                          ? const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.navy500)
                          : AppFonts.heading(14, color: AppColors.navy500),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(time, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                ]),
                const SizedBox(height: 4),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(start: 10),
                      child: Text(
                        n.bodyIn(context.tr),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.3),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  InkResponse(
                    onTap: onMenu,
                    radius: 20,
                    child: Tooltip(
                      message: context.tr('support.notif.options'),
                      child: const Icon(Icons.more_horiz, size: 24, color: AppColors.navy500),
                    ),
                  ),
                ]),
              ]),
            ),
            const SizedBox(width: 4),
          ]),
        ),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({required this.icon, required this.label, required this.onTap, this.color = AppColors.navy500});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(AppRadius.s),
        onTap: onTap,
        child: SizedBox(
          height: 56,
          child: Row(children: [
            Icon(icon, color: color),
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: AppFonts.heading(16, color: color))),
          ]),
        ),
      );
}

/// "Empty state" frame: bell in a circle, "You're all caught up".
class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(32, 48, 32, 32),
        child: Column(children: [
          Container(
            width: 161,
            height: 161,
            decoration: const BoxDecoration(color: AppColors.seablue100, shape: BoxShape.circle),
            child: const Icon(Icons.notifications_none_rounded, size: 80, color: AppColors.navy500),
          ),
          const SizedBox(height: 32),
          Text(context.tr('support.notif.emptyTitle'),
              textAlign: TextAlign.center, style: AppFonts.heading(24, height: 1.17)),
          const SizedBox(height: 8),
          Text(context.tr('support.notif.emptyBody'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, color: AppColors.textSecondary, height: 1.5)),
        ]),
      );
}
