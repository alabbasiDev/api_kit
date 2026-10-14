import 'package:api_kit/api_kit.dart';
import 'package:dio/dio.dart';

import '../models/character.dart';

/// Rick and Morty character list — paginated `{ info, results }` body.
final class CharacterDemoApi {
  CharacterDemoApi(this._dio);

  final Dio _dio;
  static final EnvelopeSchema schema = EnvelopeSchema.httpOnly();

  /// GET /character?page=1
  Future<ApiResult<Page<Character>>> listCharacters({int page = 1}) {
    return _dio
        .get<dynamic>(
          'character',
          queryParameters: <String, int>{'page': page},
        )
        .decodeEnvelope(
          schema: schema,
          decode: Decoders.page(
            Character.fromJson,
            locator: const PageLocator(
              itemsPath: <String>['results'],
              lastPagePath: <String>['info', 'pages'],
              totalPath: <String>['info', 'count'],
            ),
            currentPage: page,
          ),
        );
  }
}
