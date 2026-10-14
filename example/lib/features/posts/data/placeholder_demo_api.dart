import 'package:api_kit/api_kit.dart';
import 'package:dio/dio.dart';

import '../models/placeholder_post.dart';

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
