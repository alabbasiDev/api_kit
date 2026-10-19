import '../page/page.dart';

/// Function that turns an extracted envelope payload into a domain value.
typedef Decoder<T> = T Function(Object? payload);

/// Function that builds a domain value from a JSON object.
typedef FromJson<T> = T Function(Map<String, Object?> json);

/// Factory helpers for common payload shapes.
abstract final class Decoders {
  /// Prevents instantiation.
  const Decoders._();

  /// Decodes a single JSON object with [fromJson].
  static Decoder<T> object<T>(FromJson<T> fromJson) {
    return (Object? payload) {
      return fromJson(_requireObject(payload));
    };
  }

  /// Decodes a JSON array of objects with [fromJson].
  static Decoder<List<T>> list<T>(FromJson<T> fromJson) {
    return (Object? payload) {
      if (payload is! List) {
        throw FormatException(
          'Expected a JSON array, got ${payload.runtimeType}',
        );
      }
      return <T>[
        for (final Object? item in payload) fromJson(_requireObject(item)),
      ];
    };
  }

  /// Decodes a paginated payload into [Page] using [locator].
  ///
  /// [currentPage] is used when [PageLocator.currentPagePath] is missing.
  /// If that argument is also omitted and [PageLocator.offsetPath] is set,
  /// the index is `offset ~/ perPage + 1`.
  static Decoder<Page<T>> page<T>(
    FromJson<T> fromJson, {
    PageLocator locator = const PageLocator.laravelFlat(),
    int? currentPage,
  }) {
    return (Object? payload) {
      return locator.decodePage(payload, fromJson, currentPage: currentPage);
    };
  }

  /// Ignores the payload and returns `null` (no content).
  static Decoder<void> unit() {
    return (Object? payload) {};
  }

  /// Returns the payload unchanged.
  static Decoder<Object?> raw() {
    return (Object? payload) => payload;
  }
}

Map<String, Object?> _requireObject(Object? value) {
  if (value is Map) {
    return <String, Object?>{
      for (final MapEntry<dynamic, dynamic> entry in value.entries)
        entry.key.toString(): entry.value,
    };
  }
  throw FormatException('Expected a JSON object, got ${value.runtimeType}');
}
