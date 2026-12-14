/// CMS content models (UC009 Home, UC010 Updates, UC018 Explore).
///
/// Backend Cms module (api/explore, api/updates, api/events, api/pages) returns
/// every text as LocalizedTextDto { ar, en } (either may be null). All text is
/// bilingual (BR12); `l(lang)` picks the right one.
library;

class LText {
  const LText(this.en, this.ar);
  final String en;
  final String ar;
  String l(String lang) => lang == 'ar' ? ar : en;

  factory LText.fromJson(dynamic j) {
    if (j is Map) return LText(j['en']?.toString() ?? '', j['ar']?.toString() ?? '');
    return LText(j?.toString() ?? '', j?.toString() ?? '');
  }
  bool get isEmpty => en.isEmpty && ar.isEmpty;
}

class CallToAction {
  const CallToAction(this.label, this.link);
  final LText label;
  final String link; // in-app route ("/explore") or external URL
}

/// Mobile header "Promotional cards" - guests only.
class PromoCard {
  const PromoCard({required this.label, required this.title, required this.imageUrl, required this.cta});
  final LText label;
  final LText title;
  final String imageUrl;
  final CallToAction cta;
}

/// What's on / Trending events. Booking & favourites are out of Phase 1 scope (BR09).
class EventItem {
  const EventItem({
    required this.id,
    required this.title,
    required this.category,
    required this.imageUrl,
    required this.startsAt,
    required this.price,
    this.isNew = false,
    this.sessions,
    this.endsAt,
    this.description,
    this.location,
    this.tags = const [],
  });
  final String id;
  final LText title;
  final LText category;
  final String imageUrl;
  final DateTime startsAt;
  final LText price;
  final bool isNew;
  final int? sessions;
  // Event details (Figma "event details" screen); optional until the CMS provides them.
  final DateTime? endsAt;
  final LText? description;
  final LText? location;
  final List<LText> tags;
}

class DiscoverCard {
  const DiscoverCard({required this.label, required this.title, required this.imageUrl, required this.color, required this.link});
  final LText label;
  final LText title;
  final String imageUrl;
  final int color; // ARGB
  final String link;
}

enum EventPeriod { today, thisWeek, thisMonth }

class HomeContent {
  const HomeContent({
    required this.workingStatus,
    this.promoCards = const [],
    this.whatsOnTitle = const LText("What's on", 'ما الجديد'),
    this.whatsOn = const [],
    this.trendingTitle = const LText('Trending events', 'الفعاليات الرائجة'),
    this.trending = const [],
    this.discoverTitle = const LText('Discover more', 'اكتشف المزيد'),
    this.discover = const [],
  });
  final LText workingStatus;
  final List<PromoCard> promoCards;
  final LText whatsOnTitle;
  final List<EventItem> whatsOn;
  final LText trendingTitle;
  final List<EventItem> trending;
  final LText discoverTitle;
  final List<DiscoverCard> discover;
}

enum UpdateType { news, announcement }

class UpdateItem {
  const UpdateItem({
    required this.id,
    required this.type,
    required this.title,
    required this.brief,
    required this.body,
    required this.category,
    required this.imageUrl,
    required this.publishedAt,
    this.shareUrl,
    this.cta,
  });
  final String id;
  final UpdateType type;
  final LText title;
  final LText brief;
  final LText body;
  final LText category;
  final String imageUrl;
  final DateTime publishedAt;
  final String? shareUrl;
  final CallToAction? cta;
}

class UpdatesFilter {
  const UpdatesFilter({this.search = '', this.types = const {}, this.categories = const {}, this.dateRange});
  final String search;
  final Set<UpdateType> types;
  final Set<String> categories; // category EN key
  final String? dateRange; // last7 | last30 | last3m | older

  bool get isEmpty => search.isEmpty && types.isEmpty && categories.isEmpty && dateRange == null;

  UpdatesFilter copyWith({String? search, Set<UpdateType>? types, Set<String>? categories, String? dateRange, bool clearDate = false}) =>
      UpdatesFilter(
        search: search ?? this.search,
        types: types ?? this.types,
        categories: categories ?? this.categories,
        dateRange: clearDate ? null : (dateRange ?? this.dateRange),
      );
}

class Exhibition {
  const Exhibition({
    required this.id,
    required this.title,
    required this.brief,
    required this.imageUrl,
    required this.location,
    required this.price,
    required this.audience,
    required this.duration,
    required this.availableFrom,
    required this.availableTo,
    required this.wing,
    this.videoUrl,
    this.disclaimer,
    this.minAge,
    this.isTrending = false,
  });
  final String id;
  final LText title;
  final LText brief;
  final String imageUrl;
  final String? videoUrl;
  final LText location;
  final LText price;
  final LText audience;
  final LText duration;
  final DateTime? availableFrom; // null: no start date in the CMS
  final DateTime? availableTo; // null: open-ended
  final LText wing; // Wings > Galleries > Clusters (ALT001)
  final LText? disclaimer;
  final int? minAge;
  final bool isTrending;
}

class ExhibitionFilter {
  const ExhibitionFilter({this.search = '', this.ageGroup, this.from, this.to});
  final String search;
  final String? ageGroup; // all | 6-12 | 13-16 | 17+
  final DateTime? from;
  final DateTime? to;
}

/// Static page (About, Terms, Privacy, FAQ...) - GET /api/pages/{pageKey}.
/// [en]/[ar] are the CMS JSON blocks as sent by the backend (rendering TBD).
class ContentPage {
  const ContentPage({required this.pageKey, this.en, this.ar, this.fetchedAt});
  final String pageKey;
  final Object? en;
  final Object? ar;
  final DateTime? fetchedAt;
  Object? l(String lang) => lang == 'ar' ? (ar ?? en) : (en ?? ar);
}
