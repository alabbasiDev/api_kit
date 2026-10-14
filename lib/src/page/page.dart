/// A single page of items from a Laravel-style paginator.
final class Page<T> {
  /// Creates a page of [items] with Laravel pagination metadata.
  const Page({
    required this.items,
    required this.currentPage,
    required this.lastPage,
    this.perPage,
    this.total,
    this.from,
    this.to,
    this.path,
  });

  /// Items on this page.
  final List<T> items;

  /// Current page index (1-based).
  final int currentPage;

  /// Last available page index (1-based).
  final int lastPage;

  /// Page size, when provided by the backend.
  final int? perPage;

  /// Total item count across all pages, when provided.
  final int? total;

  /// Index of the first item on this page, when provided.
  final int? from;

  /// Index of the last item on this page, when provided.
  final int? to;

  /// Paginator path, when provided.
  final String? path;

  /// Whether another page exists after [currentPage].
  bool get hasMore => currentPage < lastPage;
}

/// Locates a Laravel paginator object inside an envelope data payload.
///
/// Use [PageLocator.laravelNested] when the paginator lives at `data.data`
/// relative to the response root (i.e. inside the envelope `data` field the
/// paginator itself has a nested `data` list).
///
/// Use [PageLocator.laravelFlat] when the envelope `data` field *is* the
/// paginator object.
final class PageLocator {
  /// Creates a locator walking [pathToPaginator] from the envelope data root.
  const PageLocator({
    this.pathToPaginator = const <String>[],
    this.itemsKey = 'data',
    this.currentPageKey = 'current_page',
    this.lastPageKey = 'last_page',
    this.perPageKey = 'per_page',
    this.totalKey = 'total',
    this.fromKey = 'from',
    this.toKey = 'to',
    this.pathKey = 'path',
  });

  /// Paginator nested one level under envelope data (`data` → paginator).
  ///
  /// Matches responses where envelope `data` is itself a paginator map whose
  /// item list is under `data`.
  const PageLocator.laravelFlat() : this();

  /// Paginator at `data.data` relative to the response root.
  ///
  /// After envelope extraction, walk one `data` segment to reach the
  /// paginator (legacy `announcement_repository` shape).
  const PageLocator.laravelNested()
      : this(pathToPaginator: const <String>['data']);

  /// Segments walked from the envelope data root to the paginator map.
  ///
  /// Empty means the data root *is* the paginator.
  final List<String> pathToPaginator;

  /// Key holding the item list inside the paginator.
  final String itemsKey;

  /// Key holding the current page number.
  final String currentPageKey;

  /// Key holding the last page number.
  final String lastPageKey;

  /// Key holding the page size.
  final String perPageKey;

  /// Key holding the total count.
  final String totalKey;

  /// Key holding the `from` index.
  final String fromKey;

  /// Key holding the `to` index.
  final String toKey;

  /// Key holding the paginator path string.
  final String pathKey;

  /// Resolves the paginator map starting from [dataRoot].
  Map<String, Object?> locatePaginator(Object? dataRoot) {
    Object? cursor = dataRoot;
    for (final String segment in pathToPaginator) {
      if (cursor is! Map) {
        throw FormatException(
          'PageLocator expected an object at "$segment", '
          'got ${cursor.runtimeType}',
        );
      }
      cursor = _asStringKeyedMap(cursor)[segment];
    }
    if (cursor is! Map) {
      throw FormatException(
        'PageLocator expected a paginator object, got ${cursor.runtimeType}',
      );
    }
    return _asStringKeyedMap(cursor);
  }

  /// Decodes a [Page] of [T] from [dataRoot] using [fromJson] per item.
  Page<T> decodePage<T>(
    Object? dataRoot,
    T Function(Map<String, Object?> json) fromJson,
  ) {
    final Map<String, Object?> paginator = locatePaginator(dataRoot);
    final Object? rawItems = paginator[itemsKey];
    if (rawItems is! List) {
      throw FormatException(
        'PageLocator expected a list at "$itemsKey", '
        'got ${rawItems.runtimeType}',
      );
    }
    final List<T> items = <T>[
      for (final Object? item in rawItems) fromJson(_requireObject(item)),
    ];
    return Page<T>(
      items: items,
      currentPage: _requireInt(paginator[currentPageKey], currentPageKey),
      lastPage: _requireInt(paginator[lastPageKey], lastPageKey),
      perPage: _readInt(paginator[perPageKey]),
      total: _readInt(paginator[totalKey]),
      from: _readInt(paginator[fromKey]),
      to: _readInt(paginator[toKey]),
      path: _readString(paginator[pathKey]),
    );
  }
}

Map<String, Object?> _asStringKeyedMap(Map<dynamic, dynamic> raw) {
  return <String, Object?>{
    for (final MapEntry<dynamic, dynamic> entry in raw.entries)
      entry.key.toString(): entry.value,
  };
}

Map<String, Object?> _requireObject(Object? value) {
  if (value is Map) {
    return _asStringKeyedMap(value);
  }
  throw FormatException('Expected a JSON object, got ${value.runtimeType}');
}

int _requireInt(Object? value, String key) {
  final int? parsed = _readInt(value);
  if (parsed == null) {
    throw FormatException('Expected int at "$key", got ${value.runtimeType}');
  }
  return parsed;
}

int? _readInt(Object? value) {
  if (value == null) {
    return null;
  }
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  if (value is String) {
    return int.tryParse(value);
  }
  return null;
}

String? _readString(Object? value) {
  if (value == null) {
    return null;
  }
  if (value is String) {
    return value;
  }
  return value.toString();
}
