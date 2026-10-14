import 'package:api_kit/api_kit.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'models.dart';

/// Live Dio client. Defaults to https://jsonplaceholder.typicode.com/
Dio createExampleDio({
  String baseUrl = 'https://jsonplaceholder.typicode.com/',
  bool enableDioLog = kDebugMode,
}) {
  final Dio dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers: <String, String>{'User-Agent': 'api_kit_example'},
    ),
  );
  dio.interceptors.add(ApiLogInterceptor(enabled: enableDioLog));
  return dio;
}

/// JSONPlaceholder has no `{error}` / `{success}` wrapper. HTTP status is the
/// contract, so every call uses [EnvelopeSchema.httpOnly].
final class PlaceholderDemoApi {
  PlaceholderDemoApi(this._dio);

  final Dio _dio;
  static final EnvelopeSchema schema = EnvelopeSchema.httpOnly();

  /// GET /posts/1
  Future<ApiResult<PlaceholderPost>> getPost() {
    return _dio
        .get<dynamic>('posts/1')
        .decodeEnvelope(
          schema: schema,
          decode: Decoders.object(PlaceholderPost.fromJson),
        );
  }

  /// GET /posts?_limit=10
  Future<ApiResult<List<PlaceholderPost>>> listPosts() {
    return _dio
        .get<dynamic>('posts', queryParameters: <String, int>{'_limit': 10})
        .decodeEnvelope(
          schema: schema,
          decode: Decoders.list(PlaceholderPost.fromJson),
        );
  }

  /// GET /posts/0 — HTTP 404 → [HttpError].
  Future<ApiResult<PlaceholderPost>> getMissingPost() {
    return _dio
        .get<dynamic>('posts/0')
        .decodeEnvelope(
          schema: schema,
          decode: Decoders.object(PlaceholderPost.fromJson),
        );
  }

  /// Same JSON as [getPost], but with the e-school schema. Strict mode
  /// throws [ApiContractError] because the body has no `error` key.
  Future<ApiResult<PlaceholderPost>> getPostWithWrongSchema() {
    return _dio
        .get<dynamic>('posts/1')
        .decodeEnvelope(
          schema: EnvelopeSchema.errorFlag(),
          decode: Decoders.object(PlaceholderPost.fromJson),
        );
  }
}

/// Rick and Morty character list — paginated `{ info, results }` body.
final class CharacterDemoApi {
  CharacterDemoApi(this._dio);

  final Dio _dio;
  static final EnvelopeSchema schema = EnvelopeSchema.httpOnly();

  /// GET /character?page=1
  Future<ApiResult<Page<Character>>> listCharacters({int page = 1}) {
    return _dio
        .get<dynamic>('character', queryParameters: <String, int>{'page': page})
        .decodeEnvelope(
          schema: schema,
          decode: (Object? payload) {
            return decodeCharacterPage(payload, page: page);
          },
        );
  }
}

/// Maps Rick and Morty `{ info, results }` into [Page].
Page<Character> decodeCharacterPage(Object? payload, {required int page}) {
  if (payload case {
    'info': {'pages': int lastPage, 'count': int total},
    'results': List<dynamic> results,
  }) {
    return Page<Character>(
      items: <Character>[
        for (final Object? item in results)
          Character.fromJson(_requireObject(item)),
      ],
      currentPage: page,
      lastPage: lastPage,
      total: total,
    );
  }
  throw FormatException(
    'Expected a Rick and Morty character page, got ${payload.runtimeType}',
  );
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
