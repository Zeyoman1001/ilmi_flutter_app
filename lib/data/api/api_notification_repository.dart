import '../../core/network/api_client.dart';
import '../models/notification_models.dart';
import '../repositories/repositories.dart';

/// HTTP implementation for NotificationsController (api/notifications).
/// Requires a session; ids are backend `long`s carried as strings.
class ApiNotificationRepository implements NotificationRepository {
  ApiNotificationRepository(this._api);
  final ApiClient _api;

  static const _pageSize = 100; // backend maximum

  Map<String, dynamic> _j(dynamic d) => (d as Map).cast<String, dynamic>();

  /// GET api/notifications?page&pageSize -> NotificationPageDto
  /// { items, page, pageSize, totalCount }, newest first. Reads every page
  /// (the screen shows one list).
  @override
  Future<List<AppNotification>> list() async {
    final all = <AppNotification>[];
    for (var page = 1; page <= 20; page++) {
      final j = _j(await _api.get('/notifications', query: {'page': page, 'pageSize': _pageSize}));
      final items = (j['items'] as List? ?? const []).map((e) => AppNotification.fromJson(_j(e))).toList();
      all.addAll(items);
      final total = (j['totalCount'] as num?)?.toInt() ?? all.length;
      if (items.length < _pageSize || all.length >= total) break;
    }
    return all;
  }

  /// UnreadCountDto { count }.
  @override
  Future<int> unreadCount() async =>
      (_j(await _api.get('/notifications/unread-count'))['count'] as num?)?.toInt() ?? 0;

  @override
  Future<void> markRead(String id) => _api.post<dynamic>('/notifications/$id/read');

  @override
  Future<void> delete(String id) => _api.delete<dynamic>('/notifications/$id');

  /// Backend "Clear All" soft-deletes EVERY notification (read or not).
  @override
  Future<void> clearAll() => _api.delete<dynamic>('/notifications');
}
