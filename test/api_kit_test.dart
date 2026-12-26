import 'package:api_kit/api_kit.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixture_loader.dart';

void main() {
  group('ApiResult', () {
    test('fold and map cover success and failure', () {
      const ApiResult<int> inputSuccess = ApiSuccess<int>(2);
      const ApiResult<int> inputFailure = ApiFailure<int>(
        BusinessError(code: '101', message: 'nope'),
      );
      final ApiResult<int> actualMapped = inputSuccess.map((int value) {
        return value * 3;
      });
      final String actualFolded = inputFailure.fold(
        onSuccess: (int data) => 'ok:$data',
        onFailure: (ApiError error) => 'err:${error.code}',
      );
      expect(actualMapped.dataOrNull, equals(6));
      expect(actualFolded, equals('err:101'));
      expect(inputSuccess.isSuccess, isTrue);
      expect(inputFailure.isFailure, isTrue);
      expect(inputFailure.errorOrNull, isA<BusinessError>());
    });
  });

  group('EnvelopeDecoder errorFlag', () {
    final EnvelopeDecoder decoder = EnvelopeDecoder(
      schema: EnvelopeSchema.errorFlag(),
    );

    test('login fixture keeps top-level token in extras', () {
      final Map<String, Object?> body = loadFixtureObject(
        'eschool_login_success.json',
      );
      final ApiResult<EnvelopePayload> actual = decoder.decode(
        body: body,
        httpStatus: 200,
        endpoint: 'auth/login',
      );
      expect(actual, isA<ApiSuccess<EnvelopePayload>>());
      expect(
        actual.dataOrNull?.data,
        equals(<String, Object?>{'id': 1, 'name': 'Ada'}),
      );
      expect(actual.dataOrNull?.extras['token'], equals('login-token-sibling'));
    });

    test('business error fixture maps to BusinessError on HTTP 200', () {
      final Map<String, Object?> body = loadFixtureObject(
        'eschool_business_error.json',
      );
      final ApiResult<EnvelopePayload> actual = decoder.decode(
        body: body,
        httpStatus: 200,
        endpoint: 'student/assignments',
      );
      expect(actual, isA<ApiFailure<EnvelopePayload>>());
      expect(actual.errorOrNull, isA<BusinessError>());
      expect(actual.errorOrNull?.code, equals('101'));
      expect(actual.errorOrNull?.message, equals('not allowed'));
    });

    test('parses string boolean flags like legacy bool.parse', () {
      final ApiResult<EnvelopePayload> actual = decoder.decode(
        body: <String, Object?>{
          'error': 'true',
          'code': '101',
          'message': 'legacy',
        },
        httpStatus: 200,
      );
      expect(actual.errorOrNull, isA<BusinessError>());
    });

    test('maps code 401 business failure to Unauthorized', () {
      final ApiResult<EnvelopePayload> actual = decoder.decode(
        body: <String, Object?>{
          'error': true,
          'code': '401',
          'message': 'expired',
        },
        httpStatus: 200,
      );
      expect(actual.errorOrNull, isA<Unauthorized>());
    });

    test('throws ApiContractError in strict mode when error key missing', () {
      expect(
        () => decoder.decode(
          body: <String, Object?>{
            'status': true,
            'success': true,
            'data': <String, Object?>{},
          },
          httpStatus: 200,
          endpoint: 'guessy/endpoint',
        ),
        throwsA(
          isA<ApiContractError>()
              .having(
                (ApiContractError error) => error.endpoint,
                'endpoint',
                'guessy/endpoint',
              )
              .having(
                (ApiContractError error) => error.observedKeys,
                'observedKeys',
                containsAll(<String>['status', 'success', 'data']),
              ),
        ),
      );
    });

    test('returns DecodingError when strict is false on mismatch', () {
      final EnvelopeDecoder soft = EnvelopeDecoder(
        schema: EnvelopeSchema.errorFlag(),
        strict: false,
      );
      final ApiResult<EnvelopePayload> actual = soft.decode(
        body: <String, Object?>{'message': 'no flag'},
        httpStatus: 200,
      );
      expect(actual.errorOrNull, isA<DecodingError>());
    });

    test('non-strict mismatch prints DecodingError once', () {
      final List<String> prints = _captureDebugPrint();
      final EnvelopeDecoder soft = EnvelopeDecoder(
        schema: EnvelopeSchema.errorFlag(),
        strict: false,
      );
      final ApiResult<EnvelopePayload> actual = soft.decode(
        body: <String, Object?>{'message': 'no flag'},
        httpStatus: 200,
      );
      expect(actual.errorOrNull, isA<DecodingError>());
      expect(_apiKitHeaders(prints), hasLength(1));
      expect(prints.join('\n'), contains('DecodingError'));
    });
  });

  group('HTTP 401 and 422', () {
    test('errorFlag maps HTTP 401 fixture to Unauthorized', () {
      final EnvelopeDecoder decoder = EnvelopeDecoder(
        schema: EnvelopeSchema.errorFlag(),
      );
      final Map<String, Object?> body = loadFixtureObject(
        'eschool_http_401.json',
      );
      final ApiResult<EnvelopePayload> actual = decoder.decode(
        body: body,
        httpStatus: 401,
        endpoint: 'auth/me',
      );
      expect(actual.errorOrNull, isA<Unauthorized>());
      expect(actual.errorOrNull?.message, equals('Unauthenticated.'));
      expect(actual.errorOrNull?.code, equals('401'));
    });

    test('errorFlag maps HTTP 422 fixture to ValidationError', () {
      final EnvelopeDecoder decoder = EnvelopeDecoder(
        schema: EnvelopeSchema.errorFlag(),
      );
      final Map<String, Object?> body = loadFixtureObject(
        'eschool_http_422.json',
      );
      final ApiResult<EnvelopePayload> actual = decoder.decode(
        body: body,
        httpStatus: 422,
        endpoint: 'auth/register',
      );
      expect(actual.errorOrNull, isA<ValidationError>());
      final ValidationError error = actual.errorOrNull! as ValidationError;
      expect(error.message, equals('The given data was invalid.'));
      expect(error.fields['email'], isNotEmpty);
      expect(error.fields['password'], isNotEmpty);
    });

    test('httpOnly maps 401 and 422 the same way', () {
      final EnvelopeDecoder decoder = EnvelopeDecoder(
        schema: EnvelopeSchema.httpOnly(),
      );
      final ApiResult<EnvelopePayload> actual401 = decoder.decode(
        body: loadFixtureObject('eschool_http_401.json'),
        httpStatus: 401,
      );
      final ApiResult<EnvelopePayload> actual422 = decoder.decode(
        body: loadFixtureObject('eschool_http_422.json'),
        httpStatus: 422,
      );
      expect(actual401.errorOrNull, isA<Unauthorized>());
      expect(actual401.errorOrNull?.code, equals('401'));
      expect(actual401.errorOrNull?.message, equals('Unauthenticated.'));
      expect(actual422.errorOrNull, isA<ValidationError>());
      final ValidationError error = actual422.errorOrNull! as ValidationError;
      expect(error.fields['email'], isNotEmpty);
      expect(error.fields['password'], isNotEmpty);
    });

    test('httpOnly prints Unauthorized once on status 401', () {
      final List<String> prints = _captureDebugPrint();
      final EnvelopeDecoder decoder = EnvelopeDecoder(
        schema: EnvelopeSchema.httpOnly(),
      );
      final ApiResult<EnvelopePayload> actual = decoder.decode(
        body: <String, Object?>{'message': 'nope'},
        httpStatus: 401,
      );
      final Iterable<String> headers = _apiKitHeaders(prints);
      expect(actual.errorOrNull, isA<Unauthorized>());
      expect(headers, hasLength(1));
      expect(headers.single, contains('Unauthorized'));
      expect(prints.join('\n'), contains('envelope_decoder.dart'));
    });
  });

  group('EnvelopeDecoder statusFlag, httpOnly, raw', () {
    test('statusFlag succeeds when success is true', () {
      final EnvelopeDecoder decoder = EnvelopeDecoder(
        schema: EnvelopeSchema.statusFlag(),
      );
      final ApiResult<EnvelopePayload> actual = decoder.decode(
        body: <String, Object?>{
          'success': true,
          'data': <String, Object?>{'ok': true},
        },
        httpStatus: 200,
      );
      expect(actual.dataOrNull?.data, equals(<String, Object?>{'ok': true}));
    });

    test('httpOnly uses status code and keeps body as data', () {
      final EnvelopeDecoder decoder = EnvelopeDecoder(
        schema: EnvelopeSchema.httpOnly(),
      );
      final ApiResult<EnvelopePayload> actualSuccess = decoder.decode(
        body: <String, Object?>{'id': 9},
        httpStatus: 201,
      );
      expect(
        actualSuccess.dataOrNull?.data,
        equals(<String, Object?>{'id': 9}),
      );
    });

    test('httpOnly keeps a string 401 body as the message', () {
      final EnvelopeDecoder decoder = EnvelopeDecoder(
        schema: EnvelopeSchema.httpOnly(),
      );
      final ApiResult<EnvelopePayload> actual = decoder.decode(
        body: 'Unauthenticated.',
        httpStatus: 401,
      );
      expect(actual.errorOrNull, isA<Unauthorized>());
      expect(actual.errorOrNull?.message, equals('Unauthenticated.'));
      expect(actual.errorOrNull?.code, equals('401'));
    });

    test('raw always succeeds with the body', () {
      final EnvelopeDecoder decoder = EnvelopeDecoder(
        schema: EnvelopeSchema.raw(),
      );
      final ApiResult<EnvelopePayload> actual = decoder.decode(
        body: 'plain',
        httpStatus: 500,
      );
      expect(actual.dataOrNull?.data, equals('plain'));
    });
  });

  group('Envelope paths', () {
    test('errorFlag reads nested paths', () {
      final EnvelopeDecoder decoder = EnvelopeDecoder(
        schema: EnvelopeSchema.errorFlag(
          errorPath: const <String>['meta', 'error'],
          dataPath: const <String>['payload', 'user'],
          messagePath: const <String>['meta', 'message'],
          codePath: const <String>['meta', 'code'],
          detailsPath: const <String>['meta', 'fields'],
        ),
      );
      final ApiResult<EnvelopePayload> actualSuccess = decoder.decode(
        body: <String, Object?>{
          'meta': <String, Object?>{'error': false},
          'payload': <String, Object?>{
            'user': <String, Object?>{'name': 'Ada'},
          },
          'token': 't',
        },
        httpStatus: 200,
      );
      expect(
        actualSuccess.dataOrNull?.data,
        equals(<String, Object?>{'name': 'Ada'}),
      );
      expect(actualSuccess.dataOrNull?.extras['token'], equals('t'));
      final ApiResult<EnvelopePayload> actualFailure = decoder.decode(
        body: <String, Object?>{
          'meta': <String, Object?>{
            'error': true,
            'message': 'Nope',
            'code': 'E1',
            'fields': <String, Object?>{
              'email': <String>['bad'],
            },
          },
        },
        httpStatus: 200,
      );
      final ValidationError error =
          actualFailure.errorOrNull! as ValidationError;
      expect(error.message, equals('Nope'));
      expect(error.code, equals('E1'));
      expect(error.fields['email'], equals(<String>['bad']));
    });

    test('errorFlag accepts only boolean-like values', () {
      final EnvelopeDecoder decoder = EnvelopeDecoder(
        schema: EnvelopeSchema.errorFlag(),
      );
      final ApiResult<EnvelopePayload> actualFailure = decoder.decode(
        body: <String, Object?>{'error': 1, 'data': <String, Object?>{}},
        httpStatus: 200,
      );
      final ApiResult<EnvelopePayload> actualSuccess = decoder.decode(
        body: <String, Object?>{
          'error': 0,
          'data': <String, Object?>{'ok': 1},
        },
        httpStatus: 200,
      );
      expect(actualFailure.errorOrNull, isA<BusinessError>());
      expect(
        actualSuccess.dataOrNull?.data,
        equals(<String, Object?>{'ok': 1}),
      );
      expect(
        () => decoder.decode(
          body: <String, Object?>{'error': 201},
          httpStatus: 200,
        ),
        throwsA(isA<ApiContractError>()),
      );
      expect(
        () => decoder.decode(
          body: <String, Object?>{'error': 'success'},
          httpStatus: 200,
        ),
        throwsA(isA<ApiContractError>()),
      );
    });

    test('statusFlag accepts built-in success values', () {
      const List<Object> inputValues = <Object>[
        true,
        1,
        1.0,
        201,
        201.0,
        'true',
        '1',
        '201',
        'success',
        'ok',
      ];
      for (final Object inputValue in inputValues) {
        final ApiResult<EnvelopePayload> actual = _decodeStatus(inputValue);
        expect(
          actual.dataOrNull?.data,
          equals(<String, Object?>{'name': 'Ada'}),
          reason: '$inputValue',
        );
      }
    });

    test('statusFlag rejects built-in failure values', () {
      const List<Object> inputValues = <Object>[
        false,
        0,
        0.0,
        400,
        'false',
        '0',
        '400',
        'error',
        'fail',
      ];
      for (final Object inputValue in inputValues) {
        final ApiResult<EnvelopePayload> actual = _decodeStatus(inputValue);
        expect(actual.errorOrNull, isA<BusinessError>(), reason: '$inputValue');
      }
    });

    test('statusFlag mismatches unrecognized status values', () {
      const List<Object> inputValues = <Object>[2, 200.9, 'maybe', 'go', 1200];
      for (final Object inputValue in inputValues) {
        expect(
          () => _decodeStatus(inputValue),
          throwsA(isA<ApiContractError>()),
          reason: '$inputValue',
        );
      }
      expect(() => _decodeStatus(null), throwsA(isA<ApiContractError>()));
      expect(
        () => _decodeStatus(null, includeStatus: false),
        throwsA(isA<ApiContractError>()),
      );
    });

    test('statusFlag adds app success and failure values', () {
      const List<Object> inputSuccessValues = <Object>['go', 1200];
      const List<Object> inputFailureValues = <Object>['stop', 1300];
      for (final Object inputValue in <Object>[
        'go',
        'GO',
        ' go ',
        1200,
        1200.0,
      ]) {
        final ApiResult<EnvelopePayload> actual = _decodeStatus(
          inputValue,
          successValues: inputSuccessValues,
          failureValues: inputFailureValues,
        );
        expect(
          actual.dataOrNull?.data,
          equals(<String, Object?>{'name': 'Ada'}),
          reason: '$inputValue',
        );
      }
      for (final Object inputValue in <Object>[true, 201]) {
        final ApiResult<EnvelopePayload> actual = _decodeStatus(
          inputValue,
          successValues: inputSuccessValues,
          failureValues: inputFailureValues,
        );
        expect(actual.isSuccess, isTrue, reason: '$inputValue');
      }
      for (final Object inputValue in <Object>['stop', 1300]) {
        final ApiResult<EnvelopePayload> actual = _decodeStatus(
          inputValue,
          successValues: inputSuccessValues,
          failureValues: inputFailureValues,
        );
        expect(actual.errorOrNull, isA<BusinessError>(), reason: '$inputValue');
      }
    });

    test('httpOnly peels data and keeps sibling extras', () {
      final EnvelopeDecoder decoder = EnvelopeDecoder(
        schema: EnvelopeSchema.httpOnly(dataPath: const <String>['data']),
      );
      final ApiResult<EnvelopePayload> actual = decoder.decode(
        body: <String, Object?>{
          'message': 'Success',
          'data': <String, Object?>{'name': 'Ada'},
          'token': 't',
        },
        httpStatus: 200,
      );
      expect(actual.dataOrNull?.data, equals(<String, Object?>{'name': 'Ada'}));
      expect(actual.dataOrNull?.extras['token'], equals('t'));
      expect(actual.dataOrNull?.extras.containsKey('message'), isFalse);
    });

    test('httpOnly mismatches a missing data path and keeps null data', () {
      final EnvelopeDecoder decoder = EnvelopeDecoder(
        schema: EnvelopeSchema.httpOnly(dataPath: const <String>['data']),
      );
      expect(
        () => decoder.decode(
          body: <String, Object?>{'message': 'Success'},
          httpStatus: 200,
        ),
        throwsA(isA<ApiContractError>()),
      );
      final ApiResult<EnvelopePayload> actual = decoder.decode(
        body: <String, Object?>{'data': null},
        httpStatus: 200,
      );
      expect(actual, isA<ApiSuccess<EnvelopePayload>>());
      expect(actual.dataOrNull?.data, isNull);
    });

    test('httpOnly reads nested message and code on HTTP 401', () {
      final EnvelopeDecoder decoder = EnvelopeDecoder(
        schema: EnvelopeSchema.httpOnly(
          messagePath: const <String>['error', 'text'],
          codePath: const <String>['error', 'id'],
        ),
      );
      final ApiResult<EnvelopePayload> actual = decoder.decode(
        body: <String, Object?>{
          'error': <String, Object?>{'text': 'Nope', 'id': 'E9'},
          'status': true,
        },
        httpStatus: 401,
      );
      expect(actual.errorOrNull, isA<Unauthorized>());
      expect(actual.errorOrNull?.message, equals('Nope'));
      expect(actual.errorOrNull?.code, equals('E9'));
    });

    test('httpOnly uses detailsPath and ignores JSON status on HTTP 201', () {
      final EnvelopeDecoder detailsDecoder = EnvelopeDecoder(
        schema: EnvelopeSchema.httpOnly(detailsPath: const <String>['errors']),
      );
      final ApiResult<EnvelopePayload> actual422 = detailsDecoder.decode(
        body: <String, Object?>{
          'message': 'Invalid',
          'errors': <String, Object?>{
            'email': <String>['bad'],
          },
        },
        httpStatus: 422,
      );
      final ValidationError error = actual422.errorOrNull! as ValidationError;
      expect(error.message, equals('Invalid'));
      expect(error.fields['email'], equals(<String>['bad']));
      final ApiResult<EnvelopePayload> actual500 = detailsDecoder.decode(
        body: <String, Object?>{
          'message': 'boom',
          'errors': <String, Object?>{
            'email': <String>['bad'],
          },
        },
        httpStatus: 500,
      );
      expect(actual500.errorOrNull, isA<HttpError>());
      expect((actual500.errorOrNull! as HttpError).statusCode, equals(500));
      final EnvelopeDecoder httpDecoder = EnvelopeDecoder(
        schema: EnvelopeSchema.httpOnly(),
      );
      final Map<String, Object?> inputBody = <String, Object?>{
        'status': false,
        'name': 'Ada',
      };
      final ApiResult<EnvelopePayload> actual201 = httpDecoder.decode(
        body: inputBody,
        httpStatus: 201,
      );
      expect(actual201.dataOrNull?.data, equals(inputBody));
    });

    test('HTTP 401 wins over a success-looking status field', () {
      final EnvelopeDecoder decoder = EnvelopeDecoder(
        schema: EnvelopeSchema.statusFlag(statusPath: const <String>['status']),
      );
      for (final Object inputStatus in <Object>[201, true]) {
        final ApiResult<EnvelopePayload> actual = decoder.decode(
          body: <String, Object?>{'status': inputStatus, 'message': 'no'},
          httpStatus: 401,
        );
        expect(actual.errorOrNull, isA<Unauthorized>(), reason: '$inputStatus');
      }
    });
  });

  group('legacy defect classes', () {
    test('does not guess status/success/code when using errorFlag', () {
      final EnvelopeDecoder decoder = EnvelopeDecoder(
        schema: EnvelopeSchema.errorFlag(),
      );
      expect(
        () => decoder.decode(
          body: <String, Object?>{
            'status': 'ok',
            'success': true,
            'code': 0,
            'data': <String, Object?>{'id': 1},
          },
          httpStatus: 200,
          endpoint: 'legacy/guess',
        ),
        throwsA(isA<ApiContractError>()),
      );
    });

    test('HTTP 200 with error true is never treated as transport success', () {
      final EnvelopeDecoder decoder = EnvelopeDecoder(
        schema: EnvelopeSchema.errorFlag(),
      );
      final ApiResult<_Item> actual = decoder.decodeAs(
        body: loadFixtureObject('eschool_business_error.json'),
        httpStatus: 200,
        decodePayload: Decoders.object(_Item.fromJson),
      );
      expect(actual.isFailure, isTrue);
      expect(actual.errorOrNull, isA<BusinessError>());
    });

    test('fixture paginators: flat vs nested depth', () {
      final EnvelopeDecoder decoder = EnvelopeDecoder(
        schema: EnvelopeSchema.errorFlag(),
      );
      final ApiResult<Page<_Item>> actualFlat = decoder.decodeAs(
        body: loadFixtureObject('eschool_announcements_page.json'),
        httpStatus: 200,
        decodePayload: Decoders.page(
          _Item.fromJson,
          locator: const PageLocator.laravelFlat(),
        ),
      );
      final ApiResult<Page<_Item>> actualNested = decoder.decodeAs(
        body: loadFixtureObject('eschool_chat_users_page.json'),
        httpStatus: 200,
        decodePayload: Decoders.page(
          _Item.fromJson,
          locator: const PageLocator.laravelNested(),
        ),
      );
      expect(actualFlat.isSuccess, isTrue);
      expect(actualFlat.dataOrNull?.items.length, equals(2));
      expect(actualFlat.dataOrNull?.hasMore, isTrue);
      expect(actualNested.isSuccess, isTrue);
      expect(actualNested.dataOrNull?.items.single.name, equals('Chat User'));
      final ApiResult<Page<_Item>> wrongDepth = decoder.decodeAs(
        body: loadFixtureObject('eschool_announcements_page.json'),
        httpStatus: 200,
        decodePayload: Decoders.page(
          _Item.fromJson,
          locator: const PageLocator.laravelNested(),
        ),
      );
      expect(wrongDepth.errorOrNull, isA<DecodingError>());
    });
  });

  group('Decoders', () {
    test('object list page unit and raw', () {
      final _Item actualObject = Decoders.object(_Item.fromJson)(
        <String, Object?>{'id': 3, 'name': 'c'},
      );
      final List<_Item> actualList = Decoders.list(_Item.fromJson)(
        <Map<String, Object?>>[
          <String, Object?>{'id': 1, 'name': 'a'},
          <String, Object?>{'id': 2, 'name': 'b'},
        ],
      );
      final Page<_Item> actualPage = Decoders.page(_Item.fromJson)(
        <String, Object?>{
          'data': <Map<String, Object?>>[
            <String, Object?>{'id': 1, 'name': 'a'},
          ],
          'current_page': 1,
          'last_page': 1,
        },
      );
      Decoders.unit()(<String, Object?>{});
      final Object? actualRaw = Decoders.raw()(42);
      expect(actualObject.id, equals(3));
      expect(actualList.length, equals(2));
      expect(actualPage.items.single.name, equals('a'));
      expect(actualPage.hasMore, isFalse);
      expect(actualRaw, equals(42));
    });

    test('list reads a nested array at path', () {
      final List<_Item> actual =
          Decoders.list(_Item.fromJson, path: const <String>['data', 'items'])(
            <String, Object?>{
              'data': <String, Object?>{
                'items': <Map<String, Object?>>[
                  <String, Object?>{'id': 1, 'name': 'a'},
                ],
                'totalItems': 1,
              },
            },
          );
      expect(actual.single.id, equals(1));
      expect(actual.single.name, equals('a'));
    });

    test('list throws when the path is missing', () {
      expect(
        () =>
            Decoders.list(
              _Item.fromJson,
              path: const <String>['data', 'items'],
            )(<String, Object?>{
              'data': <String, Object?>{'totalItems': 1},
            }),
        throwsA(
          isA<FormatException>().having(
            (FormatException error) => error.message,
            'message',
            contains('data.items'),
          ),
        ),
      );
    });

    test('list throws when the path lands on a map', () {
      expect(
        () => Decoders.list(_Item.fromJson, path: const <String>['data'])(
          <String, Object?>{
            'data': <String, Object?>{'items': <Object?>[]},
          },
        ),
        throwsFormatException,
      );
    });

    test('split paths use injected currentPage when JSON omits it', () {
      const PageLocator locator = PageLocator(
        itemsPath: <String>['results'],
        lastPagePath: <String>['info', 'pages'],
        totalPath: <String>['info', 'count'],
      );
      final Page<_Item> actual =
          Decoders.page(_Item.fromJson, locator: locator, currentPage: 2)(
            <String, Object?>{
              'info': <String, Object?>{'count': 826, 'pages': 42},
              'results': <Map<String, Object?>>[
                <String, Object?>{'id': 1, 'name': 'Rick'},
              ],
            },
          );
      expect(actual.currentPage, equals(2));
      expect(actual.lastPage, equals(42));
      expect(actual.total, equals(826));
      expect(actual.items.single.name, equals('Rick'));
      expect(actual.hasMore, isTrue);
    });

    test('JSON current_page wins over the injected currentPage', () {
      final Page<_Item> actual = Decoders.page(_Item.fromJson, currentPage: 9)(
        <String, Object?>{
          'data': <Map<String, Object?>>[
            <String, Object?>{'id': 1, 'name': 'a'},
          ],
          'current_page': 3,
          'last_page': 4,
        },
      );
      expect(actual.currentPage, equals(3));
    });

    test('offset path derives current and last page', () {
      const PageLocator locator = PageLocator(
        itemsPath: <String>['products'],
        perPagePath: <String>['limit'],
        totalPath: <String>['total'],
        offsetPath: <String>['skip'],
      );
      final Page<_Item> actual =
          Decoders.page(_Item.fromJson, locator: locator)(<String, Object?>{
            'products': <Map<String, Object?>>[
              <String, Object?>{'id': 21, 'name': 'Cucumber'},
            ],
            'total': 194,
            'skip': 20,
            'limit': 10,
          });
      expect(actual.currentPage, equals(3));
      expect(actual.lastPage, equals(20));
      expect(actual.perPage, equals(10));
      expect(actual.total, equals(194));
      expect(actual.items.single.name, equals('Cucumber'));
      expect(actual.hasMore, isTrue);
    });

    test('unaligned offset uses integer division', () {
      const PageLocator locator = PageLocator(
        itemsPath: <String>['products'],
        perPagePath: <String>['limit'],
        totalPath: <String>['total'],
        offsetPath: <String>['skip'],
      );
      final Page<_Item> actual =
          Decoders.page(_Item.fromJson, locator: locator)(<String, Object?>{
            'products': <Object?>[],
            'total': 194,
            'skip': 25,
            'limit': 10,
          });
      expect(actual.currentPage, equals(3));
    });

    test('offset total of zero yields last page 1', () {
      const PageLocator locator = PageLocator(
        itemsPath: <String>['products'],
        perPagePath: <String>['limit'],
        totalPath: <String>['total'],
        offsetPath: <String>['skip'],
      );
      final Page<_Item> actual =
          Decoders.page(_Item.fromJson, locator: locator)(<String, Object?>{
            'products': <Object?>[],
            'total': 0,
            'skip': 0,
            'limit': 10,
          });
      expect(actual.currentPage, equals(1));
      expect(actual.lastPage, equals(1));
      expect(actual.hasMore, isFalse);
    });

    test('injected currentPage wins over offset derivation', () {
      const PageLocator locator = PageLocator(
        itemsPath: <String>['products'],
        perPagePath: <String>['limit'],
        totalPath: <String>['total'],
        offsetPath: <String>['skip'],
      );
      final Page<_Item> actual =
          Decoders.page(_Item.fromJson, locator: locator, currentPage: 9)(
            <String, Object?>{
              'products': <Object?>[],
              'total': 194,
              'skip': 20,
              'limit': 10,
            },
          );
      expect(actual.currentPage, equals(9));
      expect(actual.lastPage, equals(20));
    });

    test('JSON last page wins over offset derivation', () {
      const PageLocator locator = PageLocator(
        itemsPath: <String>['products'],
        perPagePath: <String>['limit'],
        totalPath: <String>['total'],
        offsetPath: <String>['skip'],
      );
      final Page<_Item> actual =
          Decoders.page(_Item.fromJson, locator: locator)(<String, Object?>{
            'products': <Object?>[],
            'total': 194,
            'skip': 20,
            'limit': 10,
            'last_page': 7,
          });
      expect(actual.currentPage, equals(3));
      expect(actual.lastPage, equals(7));
    });

    test('laravel flat ignores offset fields', () {
      final Page<_Item> actual = Decoders.page(_Item.fromJson)(
        <String, Object?>{
          'data': <Map<String, Object?>>[
            <String, Object?>{'id': 1, 'name': 'a'},
          ],
          'current_page': 2,
          'last_page': 4,
          'per_page': 10,
          'total': 194,
          'skip': 20,
        },
      );
      expect(actual.currentPage, equals(2));
      expect(actual.lastPage, equals(4));
    });

    test('offset path rejects a non-positive page size', () {
      const PageLocator locator = PageLocator(
        itemsPath: <String>['products'],
        perPagePath: <String>['limit'],
        totalPath: <String>['total'],
        offsetPath: <String>['skip'],
      );
      expect(
        () => Decoders.page(_Item.fromJson, locator: locator)(<String, Object?>{
          'products': <Object?>[],
          'total': 194,
          'skip': 0,
          'limit': 0,
        }),
        throwsFormatException,
      );
    });

    test('offset path rejects a negative offset', () {
      const PageLocator locator = PageLocator(
        itemsPath: <String>['products'],
        perPagePath: <String>['limit'],
        totalPath: <String>['total'],
        offsetPath: <String>['skip'],
      );
      expect(
        () => Decoders.page(_Item.fromJson, locator: locator)(<String, Object?>{
          'products': <Object?>[],
          'total': 194,
          'skip': -1,
          'limit': 10,
        }),
        throwsFormatException,
      );
    });

    test('offset path rejects a missing total', () {
      const PageLocator locator = PageLocator(
        itemsPath: <String>['products'],
        perPagePath: <String>['limit'],
        totalPath: <String>['total'],
        offsetPath: <String>['skip'],
      );
      expect(
        () => Decoders.page(_Item.fromJson, locator: locator)(<String, Object?>{
          'products': <Object?>[],
          'skip': 0,
          'limit': 10,
        }),
        throwsFormatException,
      );
    });

    test('missing current page in JSON and argument throws', () {
      const PageLocator locator = PageLocator(
        itemsPath: <String>['results'],
        currentPagePath: <String>['info', 'page'],
        lastPagePath: <String>['info', 'pages'],
      );
      expect(
        () => Decoders.page(_Item.fromJson, locator: locator)(<String, Object?>{
          'info': <String, Object?>{'pages': 2},
          'results': <Object?>[],
        }),
        throwsFormatException,
      );
    });

    test('decodeAs surfaces DecodingError on bad payload shape', () {
      final List<String> prints = _captureDebugPrint();
      final EnvelopeDecoder decoder = EnvelopeDecoder(
        schema: EnvelopeSchema.errorFlag(),
      );
      final ApiResult<_Item> actual = decoder.decodeAs(
        body: <String, Object?>{
          'error': false,
          'data': <Object?>['not', 'an', 'object'],
        },
        httpStatus: 200,
        decodePayload: Decoders.object(_Item.fromJson),
      );
      final DecodingError error = actual.errorOrNull! as DecodingError;
      expect(error, isA<DecodingError>());
      expect(error.message, contains('FormatException'));
      expect(error.toString(), contains('DecodingError'));
      expect(error.toString(), contains('FormatException'));
      expect(error.toString(), contains('decoders.dart'));
      expect(_apiKitHeaders(prints), hasLength(1));
      expect(prints.join('\n'), contains('DecodingError'));
      actual.map((_Item item) => item);
      expect(_apiKitHeaders(prints), hasLength(1));
    });
  });
}

ApiResult<EnvelopePayload> _decodeStatus(
  Object? status, {
  bool includeStatus = true,
  List<Object> successValues = const <Object>[],
  List<Object> failureValues = const <Object>[],
}) {
  final Map<String, Object?> body = <String, Object?>{
    'data': <String, Object?>{'name': 'Ada'},
  };
  if (includeStatus) {
    body['status'] = status;
  }
  return EnvelopeDecoder(
    schema: EnvelopeSchema.statusFlag(
      statusPath: const <String>['status'],
      dataPath: const <String>['data'],
      successValues: successValues,
      failureValues: failureValues,
    ),
  ).decode(body: body, httpStatus: 200);
}

List<String> _captureDebugPrint() {
  final List<String> prints = <String>[];
  final DebugPrintCallback originalDebugPrint = debugPrint;
  debugPrint = (String? message, {int? wrapWidth}) {
    prints.add(message ?? '');
  };
  addTearDown(() {
    debugPrint = originalDebugPrint;
  });
  return prints;
}

Iterable<String> _apiKitHeaders(List<String> prints) {
  return prints.where((String line) => line.contains('[api_kit]'));
}

final class _Item {
  const _Item({required this.id, required this.name});

  factory _Item.fromJson(Map<String, Object?> json) {
    return _Item(id: json['id']! as int, name: json['name']! as String);
  }

  final int id;
  final String name;
}
