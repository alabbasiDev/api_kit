/// A single page of items from a paginated payload.
final class Page<T> {
  /// Creates a page of [items] with pagination metadata.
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

/// Locates page fields inside an envelope data payload.
///
/// Each field is a path from the payload root. Paths may point at different
/// maps. [PageLocator.laravelFlat] and [PageLocator.laravelNested] cover the
/// two Laravel shapes. Pass a custom locator for any other JSON layout.
///
/// [currentPagePath] may be absent when the caller supplies [currentPage] to
/// [decodePage] (the page number lived on the request, not in the body).
/// Set [offsetPath] to derive both page numbers from an offset, page size,
/// and total instead.
final class PageLocator {
  /// Creates a locator. Defaults match a flat Laravel paginator.
  const PageLocator({
    this.itemsPath = const <String>['data'],
    this.currentPagePath = const <String>['current_page'],
    this.lastPagePath = const <String>['last_page'],
    this.perPagePath = const <String>['per_page'],
    this.totalPath = const <String>['total'],
    this.fromPath = const <String>['from'],
    this.toPath = const <String>['to'],
    this.pathPath = const <String>['path'],
    this.offsetPath,
  });

  /// Envelope `data` *is* the paginator (`data`, `current_page`, `last_page`).
  const PageLocator.laravelFlat() : this();

  /// Paginator nested one level under envelope data (`data.data` item list).
  const PageLocator.laravelNested()
    : this(
        itemsPath: const <String>['data', 'data'],
        currentPagePath: const <String>['data', 'current_page'],
        lastPagePath: const <String>['data', 'last_page'],
        perPagePath: const <String>['data', 'per_page'],
        totalPath: const <String>['data', 'total'],
        fromPath: const <String>['data', 'from'],
        toPath: const <String>['data', 'to'],
        pathPath: const <String>['data', 'path'],
      );

  /// Path to the item list.
  final List<String> itemsPath;

  /// Path to the current page number.
  ///
  /// Optional when [decodePage] gets one, or when [offsetPath] is set.
  final List<String> currentPagePath;

  /// Path to the last page number. Required unless [offsetPath] is set.
  final List<String> lastPagePath;

  /// Path to the page size. Optional.
  final List<String> perPagePath;

  /// Path to the total item count. Optional.
  final List<String> totalPath;

  /// Path to the `from` index. Optional.
  final List<String> fromPath;

  /// Path to the `to` index. Optional.
  final List<String> toPath;

  /// Path to the paginator path string. Optional.
  final List<String> pathPath;

  /// Path to a zero-based item offset, such as DummyJSON `skip`.
  ///
  /// When set, a missing current page is `offset ~/ perPage + 1`, and a
  /// missing last page is `(total + perPage - 1) ~/ perPage`. A total of 0
  /// yields last page 1. Null leaves Laravel locators unchanged.
  final List<String>? offsetPath;

  /// Decodes a [Page] of [T] from [dataRoot] using [fromJson] per item.
  ///
  /// [currentPage] is used when [currentPagePath] is missing. If that
  /// argument is also omitted and [offsetPath] is set, the index comes from
  /// the offset.
  Page<T> decodePage<T>(
    Object? dataRoot,
    T Function(Map<String, Object?> json) fromJson, {
    int? currentPage,
  }) {
    final Object? rawItems = _readAt(dataRoot, itemsPath);
    if (rawItems is! List) {
      throw FormatException(
        'PageLocator expected a list at "${_join(itemsPath)}", '
        'got ${rawItems.runtimeType}',
      );
    }
    final List<T> items = <T>[
      for (final Object? item in rawItems) fromJson(_requireObject(item)),
    ];
    return Page<T>(
      items: items,
      currentPage: _resolveCurrentPage(dataRoot, currentPage),
      lastPage: _resolveLastPage(dataRoot),
      perPage: _readInt(_readAt(dataRoot, perPagePath)),
      total: _readInt(_readAt(dataRoot, totalPath)),
      from: _readInt(_readAt(dataRoot, fromPath)),
      to: _readInt(_readAt(dataRoot, toPath)),
      path: _readString(_readAt(dataRoot, pathPath)),
    );
  }

  int _resolveCurrentPage(Object? dataRoot, int? currentPage) {
    final Object? raw = _readAt(dataRoot, currentPagePath);
    if (raw != null) {
      return _requireInt(raw, _join(currentPagePath));
    }
    if (currentPage != null) {
      return currentPage;
    }
    final List<String>? offsetPath = this.offsetPath;
    if (offsetPath != null) {
      return _deriveCurrentPage(dataRoot, offsetPath);
    }
    throw FormatException(
      'Expected int at "${_join(currentPagePath)}", got null',
    );
  }

  int _resolveLastPage(Object? dataRoot) {
    final Object? raw = _readAt(dataRoot, lastPagePath);
    if (raw != null) {
      return _requireInt(raw, _join(lastPagePath));
    }
    if (offsetPath != null) {
      return _deriveLastPage(dataRoot);
    }
    return _requireInt(raw, _join(lastPagePath));
  }

  int _deriveCurrentPage(Object? dataRoot, List<String> offsetPath) {
    final int perPage = _requirePositivePerPage(dataRoot);
    final int offset = _requireInt(
      _readAt(dataRoot, offsetPath),
      _join(offsetPath),
    );
    if (offset < 0) {
      throw FormatException(
        'Expected a non-negative offset at "${_join(offsetPath)}", '
        'got $offset',
      );
    }
    return (offset ~/ perPage) + 1;
  }

  int _deriveLastPage(Object? dataRoot) {
    final int perPage = _requirePositivePerPage(dataRoot);
    final int total = _requireInt(
      _readAt(dataRoot, totalPath),
      _join(totalPath),
    );
    if (total < 0) {
      throw FormatException(
        'Expected a non-negative total at "${_join(totalPath)}", got $total',
      );
    }
    if (total == 0) {
      return 1;
    }
    return (total + perPage - 1) ~/ perPage;
  }

  int _requirePositivePerPage(Object? dataRoot) {
    final int perPage = _requireInt(
      _readAt(dataRoot, perPagePath),
      _join(perPagePath),
    );
    if (perPage <= 0) {
      throw FormatException(
        'Expected a positive page size at "${_join(perPagePath)}", '
        'got $perPage',
      );
    }
    return perPage;
  }
}

Object? _readAt(Object? root, List<String> path) {
  Object? cursor = root;
  for (final String segment in path) {
    if (cursor is! Map) {
      return null;
    }
    final Map<String, Object?> map = _asStringKeyedMap(cursor);
    if (!map.containsKey(segment)) {
      return null;
    }
    cursor = map[segment];
  }
  return cursor;
}

String _join(List<String> path) => path.join('.');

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
