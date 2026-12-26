import 'dart:convert';
import 'dart:typed_data';

import 'package:api_kit/api_kit.dart';
import 'package:api_kit/testing.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DioEnvelope', () {
    test(
      'decodeEnvelope maps errorFlag success through Decoders.object',
      () async {
        final Dio dio = _jsonDio(
          statusCode: 200,
          body: <String, Object?>{
            'error': false,
            'data': <String, Object?>{'id': 7, 'name': 'ada'},
          },
        );
        final ApiResult<_User> actual = await dio
            .get<dynamic>('users/7')
            .decodeEnvelope(
              schema: EnvelopeSchema.errorFlag(),
              decode: Decoders.object(_User.fromJson),
            );
        expect(actual.dataOrNull?.id, equals(7));
        dio.close();
      },
    );

    test('decodeEnvelopePayload keeps login token extras', () async {
      final Dio dio = _jsonDio(
        statusCode: 200,
        body: <String, Object?>{
          'error': false,
          'data': <String, Object?>{'id': 1, 'name': 'ada'},
          'token': 'secret-token',
        },
      );
      final ApiResult<_Login> actual = await dio
          .post<dynamic>('auth/login')
          .decodeEnvelopePayload(
            schema: EnvelopeSchema.errorFlag(),
            decode: (EnvelopePayload payload) {
              final _User user = Decoders.object(_User.fromJson)(payload.data);
              return _Login(
                user: user,
                token: payload.extras['token']! as String,
              );
            },
          );
      expect(actual.dataOrNull?.token, equals('secret-token'));
      dio.close();
    });

    test('maps timeout DioException without a response', () async {
      final DioException error = DioException(
        requestOptions: RequestOptions(path: '/x'),
        type: DioExceptionType.connectionTimeout,
        message: 'timed out',
      );
      expect(error.toApiError(), isA<RequestTimeout>());
    });

    test('uses the schema configured on Dio', () async {
      final Dio dio = _jsonDio(
        statusCode: 200,
        body: <String, Object?>{
          'error': false,
          'data': <String, Object?>{'id': 7, 'name': 'ada'},
        },
      );
      dio.configureApiKit(schema: EnvelopeSchema.errorFlag());
      final ApiResult<_User> actual = await dio
          .get<dynamic>('users/7')
          .decodeEnvelope(decode: Decoders.object(_User.fromJson));
      expect(actual.dataOrNull?.id, equals(7));
      dio.close();
    });

    test('call-site schema overrides the Dio config', () async {
      final Dio dio = _jsonDio(
        statusCode: 200,
        body: <String, Object?>{'id': 7, 'name': 'ada'},
      );
      dio.configureApiKit(schema: EnvelopeSchema.httpOnly());
      await expectLater(
        dio
            .get<dynamic>('users/7')
            .decodeEnvelope(
              schema: EnvelopeSchema.errorFlag(),
              decode: Decoders.object(_User.fromJson),
            ),
        throwsA(isA<ApiContractError>()),
      );
      dio.close();
    });

    test('throws StateError when no schema is configured or passed', () async {
      final Dio dio = _jsonDio(
        statusCode: 200,
        body: <String, Object?>{'id': 7},
      );
      await expectLater(
        dio
            .get<dynamic>('users/7')
            .decodeEnvelope(decode: Decoders.object(_User.fromJson)),
        throwsA(
          isA<StateError>().having(
            (StateError error) => error.message,
            'message',
            contains('configureApiKit'),
          ),
        ),
      );
      dio.close();
    });

    test('omitted endpoint uses the response path', () async {
      final Dio dio = _jsonDio(
        statusCode: 200,
        body: <String, Object?>{'id': 7},
      );
      dio.configureApiKit(schema: EnvelopeSchema.errorFlag());
      await expectLater(
        dio
            .get<dynamic>('users/7')
            .decodeEnvelope(decode: Decoders.object(_User.fromJson)),
        throwsA(
          isA<ApiContractError>().having(
            (ApiContractError error) => error.endpoint,
            'endpoint',
            '/users/7',
          ),
        ),
      );
      dio.close();
    });

    test('omitted endpoint uses the Dio error response path', () async {
      final Dio dio = _jsonDio(
        statusCode: 200,
        body: <String, Object?>{'id': 7},
        throwWithResponse: true,
      );
      dio.configureApiKit(schema: EnvelopeSchema.errorFlag());
      await expectLater(
        dio
            .get<dynamic>('users/7')
            .decodeEnvelope(decode: Decoders.object(_User.fromJson)),
        throwsA(
          isA<ApiContractError>().having(
            (ApiContractError error) => error.endpoint,
            'endpoint',
            '/users/7',
          ),
        ),
      );
      dio.close();
    });

    test('hides the endpoint when showEndpointOnError is false', () async {
      final Dio dio = _jsonDio(
        statusCode: 200,
        body: <String, Object?>{'id': 7},
      );
      dio.configureApiKit(
        schema: EnvelopeSchema.errorFlag(),
        showEndpointOnError: false,
      );
      await expectLater(
        dio
            .get<dynamic>('users/7')
            .decodeEnvelope(decode: Decoders.object(_User.fromJson)),
        throwsA(
          isA<ApiContractError>()
              .having(
                (ApiContractError error) => error.endpoint,
                'endpoint',
                isNull,
              )
              .having(
                (ApiContractError error) => error.toString(),
                'toString',
                isNot(contains('endpoint:')),
              ),
        ),
      );
      dio.close();
    });

    test('explicit endpoint is kept when the path is hidden', () async {
      final Dio dio = _jsonDio(
        statusCode: 200,
        body: <String, Object?>{'id': 7},
      );
      dio.configureApiKit(
        schema: EnvelopeSchema.errorFlag(),
        showEndpointOnError: false,
      );
      await expectLater(
        dio
            .get<dynamic>('users/7')
            .decodeEnvelope(
              endpoint: 'custom/label',
              decode: Decoders.object(_User.fromJson),
            ),
        throwsA(
          isA<ApiContractError>().having(
            (ApiContractError error) => error.endpoint,
            'endpoint',
            'custom/label',
          ),
        ),
      );
      dio.close();
    });

    test('configured httpOnly dataPath peels the payload', () async {
      final Dio dio = _jsonDio(
        statusCode: 200,
        body: <String, Object?>{
          'data': <String, Object?>{'name': 'Ada'},
        },
      );
      dio.configureApiKit(
        schema: EnvelopeSchema.httpOnly(dataPath: const <String>['data']),
      );
      final ApiResult<String> actual = await dio
          .get<dynamic>('doctors/1')
          .decodeEnvelope(
            decode: Decoders.object(
              (Map<String, Object?> json) => json['name']! as String,
            ),
          );
      expect(actual.dataOrNull, equals('Ada'));
      dio.close();
    });
  });

  group('EnvelopeSchemaConformance three-app spike', () {
    test('errorFlag schema matches captured e-school fixtures', () {
      final Object? login = FixtureLoader.loadJsonSync(
        'test/fixtures/eschool_login_success.json',
      );
      final Object? business = FixtureLoader.loadJsonSync(
        'test/fixtures/eschool_business_error.json',
      );
      final Object? announcements = FixtureLoader.loadJsonSync(
        'test/fixtures/eschool_announcements_page.json',
      );
      final Object? chatUsers = FixtureLoader.loadJsonSync(
        'test/fixtures/eschool_chat_users_page.json',
      );
      final List<String> issues = EnvelopeSchemaConformance.check(
        schema: EnvelopeSchema.errorFlag(),
        cases: <EnvelopeFixtureCase>[
          EnvelopeFixtureCase(
            name: 'login_success',
            body: login,
            httpStatus: 200,
            expectSuccess: true,
          ),
          EnvelopeFixtureCase(
            name: 'business_error',
            body: business,
            httpStatus: 200,
            expectSuccess: false,
            expectedErrorType: BusinessError,
          ),
          EnvelopeFixtureCase(
            name: 'announcements_page',
            body: announcements,
            httpStatus: 200,
            expectSuccess: true,
          ),
          EnvelopeFixtureCase(
            name: 'chat_users_page',
            body: chatUsers,
            httpStatus: 200,
            expectSuccess: true,
          ),
        ],
      );
      expect(issues, isEmpty);
    });
  });
}

Dio _jsonDio({
  required int statusCode,
  required Object? body,
  bool throwWithResponse = false,
}) {
  final Dio dio = Dio(
    BaseOptions(
      baseUrl: 'https://example.com/',
      validateStatus: (int? status) => true,
    ),
  );
  dio.httpClientAdapter = _JsonAdapter(
    statusCode: statusCode,
    body: body,
    throwWithResponse: throwWithResponse,
  );
  return dio;
}

final class _User {
  const _User({required this.id, required this.name});

  factory _User.fromJson(Map<String, Object?> json) {
    return _User(id: json['id']! as int, name: json['name']! as String);
  }

  final int id;
  final String name;
}

final class _Login {
  const _Login({required this.user, required this.token});

  final _User user;
  final String token;
}

final class _JsonAdapter implements HttpClientAdapter {
  _JsonAdapter({
    required this.statusCode,
    required this.body,
    required this.throwWithResponse,
  });

  final int statusCode;
  final Object? body;
  final bool throwWithResponse;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (throwWithResponse) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.badResponse,
        response: Response<Object?>(
          requestOptions: options,
          statusCode: statusCode,
          data: body,
        ),
      );
    }
    return ResponseBody.fromString(
      jsonEncode(body),
      statusCode,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
