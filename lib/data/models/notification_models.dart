/// Notifications center (UC020).
///
/// Backend NotificationDto { id (long), templateCode (MSG001-MSG005),
/// category (Account|Security|Marketing|Newsletter), parameters, isRead,
/// readAt, createdAt } carries no text: the app renders the template in the
/// user's language (`notif.<code>.title` / `.body` keys, `{param}`
/// placeholders). [title]/[body] are used when there is no template (mock).
class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.createdAt,
    this.isRead = false,
    this.templateCode,
    this.category,
    this.parameters = const {},
  });
  final String id;
  final String title;
  final String body;
  final DateTime createdAt;
  final bool isRead;
  final String? templateCode;
  final String? category;
  final Map<String, String> parameters;

  /// Localized title. [tr] is AppLocalizations.t (unknown keys come back as-is).
  String titleIn(String Function(String key, [Map<String, String>? args]) tr) =>
      _render(tr, 'title', title);

  String bodyIn(String Function(String key, [Map<String, String>? args]) tr) =>
      _render(tr, 'body', body);

  String _render(String Function(String key, [Map<String, String>? args]) tr, String part, String fallback) {
    final code = templateCode;
    if (code == null) return fallback;
    final key = 'notif.$code.$part';
    final s = tr(key, parameters);
    return s == key ? (fallback.isNotEmpty ? fallback : code) : s;
  }

  AppNotification copyWith({bool? isRead}) => AppNotification(
        id: id,
        title: title,
        body: body,
        createdAt: createdAt,
        isRead: isRead ?? this.isRead,
        templateCode: templateCode,
        category: category,
        parameters: parameters,
      );

  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
        id: j['id'].toString(),
        title: j['title'] as String? ?? '',
        body: j['body'] as String? ?? '',
        createdAt: DateTime.parse(j['createdAt'] as String).toLocal(),
        isRead: j['isRead'] as bool? ?? false,
        templateCode: j['templateCode'] as String?,
        category: j['category'] as String?,
        parameters: (j['parameters'] as Map? ?? const {})
            .map((k, v) => MapEntry(k.toString(), v?.toString() ?? '')),
      );
}
