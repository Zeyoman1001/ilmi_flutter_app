import '../../core/network/api_client.dart';
import '../models/content_models.dart';
import '../repositories/repositories.dart';

/// HTTP implementation for the Cms module controllers. Every endpoint is
/// public and returns both languages as LocalizedTextDto { ar, en }.
///
/// The backend reads a local CMS cache filled by a sync job that does not
/// exist yet: until it runs, lists are empty and details answer 404
/// (cms.*_not_found).
///
/// Filters the backend does not support (search, date ranges, age groups,
/// several types/categories) are applied on the client, as the mock does.
class ApiContentRepository implements ContentRepository {
  ApiContentRepository(this._api);
  final ApiClient _api;

  static const _maxPage = 100; // backend pageSize / limit upper bound

  // Small lookups that rarely change, cached per repository instance.
  Future<Map<String, _Node>>? _nodes;
  Future<Map<int, LText>>? _categories;

  Map<String, dynamic> _j(dynamic d) => (d as Map).cast<String, dynamic>();
  List<Map<String, dynamic>> _list(dynamic d) => (d as List? ?? const []).map(_j).toList();

  /// LocalizedTextDto -> LText. A missing translation falls back to the other language.
  static LText _t(dynamic j) {
    if (j is! Map) return const LText('', '');
    final en = j['en']?.toString() ?? '';
    final ar = j['ar']?.toString() ?? '';
    return LText(en.isEmpty ? ar : en, ar.isEmpty ? en : ar);
  }

  static DateTime? _date(dynamic s) => s == null ? null : DateTime.parse(s.toString()).toLocal();

  // ---------------------------------------------------------------- lookups
  Future<Map<String, _Node>> _nodeMap() => _nodes ??= () async {
        try {
          final rows = _list(await _api.get('/explore/nodes'));
          return {
            for (final r in rows)
              r['id'].toString(): _Node(r['parentId']?.toString(), r['nodeType']?.toString() ?? '', _t(r['name'])),
          };
        } catch (_) {
          _nodes = null; // retry next time
          rethrow;
        }
      }();

  Future<Map<int, LText>> _categoryMap() => _categories ??= () async {
        try {
          final rows = _list(await _api.get('/updates/categories'));
          return {for (final r in rows) (r['id'] as num).toInt(): _t(r['name'])};
        } catch (_) {
          _categories = null;
          rethrow;
        }
      }();

  /// The Wing an exhibition belongs to (walking up from its node), else the node's own name.
  LText _wing(Map<String, _Node> nodes, String? nodeId) {
    var id = nodeId;
    _Node? first;
    for (var guard = 0; id != null && guard < 10; guard++) {
      final n = nodes[id];
      if (n == null) break;
      first ??= n;
      if (n.type == 'Wing') return n.name;
      id = n.parentId;
    }
    return first?.name ?? const LText('', '');
  }

  // ---------------------------------------------------------------- mapping
  /// EventDto { id, startsAt, endsAt, imageUrl, title, description }.
  EventItem _event(Map<String, dynamic> j) => EventItem(
        id: j['id'].toString(),
        title: _t(j['title']),
        category: const LText('', ''), // not in EventDto
        imageUrl: j['imageUrl']?.toString() ?? '',
        startsAt: _date(j['startsAt'])!,
        endsAt: _date(j['endsAt']),
        price: const LText('', ''), // not in EventDto
        description: _t(j['description']),
      );

  /// Trending exhibitions are shown in the Home "recommended" rows, which use EventItem.
  EventItem _trendingAsEvent(Map<String, dynamic> j, Map<String, _Node> nodes) => EventItem(
        id: j['id'].toString(),
        title: _t(j['name']),
        category: _categoryOrWing(j, nodes),
        imageUrl: j['imageUrl']?.toString() ?? '',
        startsAt: _date(j['availabilityFrom']) ?? DateTime.now(),
        endsAt: _date(j['availabilityTo']),
        price: const LText('', ''),
      );

  LText _categoryOrWing(Map<String, dynamic> j, Map<String, _Node> nodes) {
    final wing = _wing(nodes, j['nodeId']?.toString());
    if (!wing.isEmpty) return wing;
    final c = j['category']?.toString() ?? '';
    return LText(c, c);
  }

  /// ExhibitionSummaryDto (list) or ExhibitionDetailDto (detail: description, location...).
  Exhibition _exhibition(Map<String, dynamic> j, Map<String, _Node> nodes) {
    final disclaimer = _t(j['disclaimer']);
    return Exhibition(
      id: j['id'].toString(),
      title: _t(j['name']),
      brief: _t(j['description']),
      imageUrl: j['imageUrl']?.toString() ?? '',
      videoUrl: j['videoUrl']?.toString(),
      location: _t(j['location']),
      price: _t(j['price']),
      audience: _t(j['targetAudience']),
      duration: _t(j['duration']),
      availableFrom: _date(j['availabilityFrom']),
      availableTo: _date(j['availabilityTo']),
      wing: _categoryOrWing(j, nodes),
      disclaimer: disclaimer.isEmpty ? null : disclaimer,
      minAge: (j['targetAgeMin'] as num?)?.toInt(),
      isTrending: j['isTrending'] as bool? ?? false,
    );
  }

  /// UpdateSummaryDto (body = brief) or UpdateDetailDto (with body).
  UpdateItem _update(Map<String, dynamic> j, Map<int, LText> categories) {
    final brief = _t(j['brief']);
    return UpdateItem(
      id: j['id'].toString(),
      type: j['updateType'] == 'Announcement' ? UpdateType.announcement : UpdateType.news,
      title: _t(j['title']),
      brief: brief,
      body: j.containsKey('body') ? _t(j['body']) : brief,
      category: categories[(j['categoryId'] as num?)?.toInt()] ?? const LText('', ''),
      imageUrl: j['imageUrl']?.toString() ?? '',
      publishedAt: _date(j['publishedAt'])!,
    );
  }

  // ---------------------------------------------------------------- API
  /// No Home aggregate endpoint: composed from events/upcoming (What's on) and
  /// explore/exhibitions/trending (Recommended). Working hours, promo cards
  /// and "Discover more" have no backend source yet and stay empty.
  @override
  Future<HomeContent> home() async {
    final r = await Future.wait<dynamic>([
      _api.get('/events/upcoming', query: {'limit': 20}),
      _api.get('/explore/exhibitions/trending'),
      _nodeMap().catchError((_) => <String, _Node>{}),
    ]);
    final nodes = r[2] as Map<String, _Node>;
    return HomeContent(
      workingStatus: const LText('', ''),
      whatsOn: _list(r[0]).map(_event).toList(),
      trending: _list(r[1]).map((j) => _trendingAsEvent(j, nodes)).toList(),
    );
  }

  /// GET events/upcoming (not yet ended, soonest first), cut to the period.
  @override
  Future<List<EventItem>> whatsOn(EventPeriod period) async {
    final now = DateTime.now();
    final end = switch (period) {
      EventPeriod.today => DateTime(now.year, now.month, now.day + 1),
      EventPeriod.thisWeek => now.add(const Duration(days: 7)),
      EventPeriod.thisMonth => now.add(const Duration(days: 31)),
    };
    final rows = _list(await _api.get('/events/upcoming', query: {'limit': _maxPage}));
    return rows.map(_event).where((e) => e.startsAt.isBefore(end)).toList();
  }

  /// GET updates?page=1&pageSize=100[&type=News|Announcement] -> UpdatePageDto { items, page, pageSize, totalCount }.
  @override
  Future<List<UpdateItem>> updates(UpdatesFilter f) async {
    final query = <String, dynamic>{'page': 1, 'pageSize': _maxPage};
    if (f.types.length == 1) query['type'] = f.types.first == UpdateType.announcement ? 'Announcement' : 'News';
    final page = _j(await _api.get('/updates', query: query));
    final categories = await _categoryMap().catchError((_) => <int, LText>{});
    final now = DateTime.now();
    final q = f.search.trim().toLowerCase();
    return _list(page['items']).map((j) => _update(j, categories)).where((u) {
      if (f.types.isNotEmpty && !f.types.contains(u.type)) return false;
      if (f.categories.isNotEmpty && !f.categories.contains(u.category.en)) return false;
      if (q.isNotEmpty && !'${u.title.en} ${u.title.ar} ${u.brief.en} ${u.brief.ar}'.toLowerCase().contains(q)) {
        return false;
      }
      final age = now.difference(u.publishedAt).inDays;
      return switch (f.dateRange) {
        'last7' => age <= 7,
        'last30' => age <= 30,
        'last3m' => age <= 90,
        'older' => age > 90,
        _ => true,
      };
    }).toList();
  }

  @override
  Future<UpdateItem> update(String id) async {
    final j = _j(await _api.get('/updates/$id'));
    final categories = await _categoryMap().catchError((_) => <int, LText>{});
    return _update(j, categories);
  }

  /// GET explore/exhibitions (not ended, display order); filtered on the client.
  @override
  Future<List<Exhibition>> exhibitions(ExhibitionFilter f) async {
    final rows = _list(await _api.get('/explore/exhibitions'));
    final nodes = await _nodeMap().catchError((_) => <String, _Node>{});
    final q = f.search.trim().toLowerCase();
    return rows.map((j) => _exhibition(j, nodes)).where((x) {
      if (q.isNotEmpty && !'${x.title.en} ${x.title.ar}'.toLowerCase().contains(q)) return false;
      final min = x.minAge ?? 0;
      switch (f.ageGroup) {
        case '6-12':
          if (min > 12) return false;
        case '13-16':
          if (min > 16) return false;
      }
      if (f.from != null && x.availableTo != null && x.availableTo!.isBefore(f.from!)) return false;
      if (f.to != null && x.availableFrom != null && x.availableFrom!.isAfter(f.to!)) return false;
      return true;
    }).toList();
  }

  @override
  Future<Exhibition> exhibition(String id) async {
    final j = _j(await _api.get('/explore/exhibitions/$id'));
    final nodes = await _nodeMap().catchError((_) => <String, _Node>{});
    return _exhibition(j, nodes);
  }

  /// ContentPageDto { pageKey, ar, en (CMS JSON blocks), fetchedAt }.
  @override
  Future<ContentPage> page(String pageKey) async {
    final j = _j(await _api.get('/pages/${Uri.encodeComponent(pageKey)}'));
    return ContentPage(
      pageKey: j['pageKey']?.toString() ?? pageKey,
      en: j['en'],
      ar: j['ar'],
      fetchedAt: _date(j['fetchedAt']),
    );
  }
}

class _Node {
  const _Node(this.parentId, this.type, this.name);
  final String? parentId;
  final String type; // Wing | Gallery | Cluster
  final LText name;
}
