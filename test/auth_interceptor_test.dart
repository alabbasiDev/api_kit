import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:api_kit/api_kit.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SingleFlight', () {
    test('concurrent callers share one in-flight action', () async {
      int runs = 0;
      final SingleFlight<int> flight = SingleFlight<int>();
      final Completer<void> gate = Completer<void>();
      Future<int> action() async {
        runs += 1;
        await gate.future;
        return 42;
      }

      final Future<int> first = flight.run(action);
      final Future<int> second = flight.run(action);
      final Future<int> third = flight.run(action);
      expect(flight.hasInFlight, isTrue);
      gate.complete();
      final List<int> actual = await Future.wait(<Future<int>>[
        first,
        second,
        third,
      ]);
      expect(runs, equals(1));
      expect(actual, equals(<int>[42, 42, 42]));
      expect(flight.hasInFlight, isFalse);
    });
  });

  group('BearerAuthInterceptor', () {
    test('N concurrent 401s trigger exactly one refresh and all succeed',
        () async {
      final InMemoryTokenStore store =
          InMemoryTokenStore(initialToken: 'old-token');
      final _CountingRefresher refresher = _CountingRefresher(
        onRefresh: () async {
          await Future<void>.delayed(const Duration(milliseconds: 30));
          return 'new-token';
        },
      );
      final _AuthRecordingAdapter adapter = _AuthRecordingAdapter();
      final Dio dio = _dioWithAuth(
        adapter: adapter,
        store: store,
        refresher: refresher,
      );
      final List<Response<dynamic>> actual = await Future.wait(
        <Future<Response<dynamic>>>[
          for (int i = 0; i < 5; i++) dio.get<dynamic>('secure/$i'),
        ],
      );
      expect(refresher.refreshCount, equals(1));
      expect(await store.readAccessToken(), equals('new-token'));
      expect(
        actual.every((Response<dynamic> r) => r.statusCode == 200),
        isTrue,
      );
      expect(adapter.unauthorizedCount, equals(5));
      expect(adapter.authorizedCount, equals(5));
      dio.close();
    });

    test('without refresher, each 401 notifies the sink', () async {
      final InMemoryTokenStore store =
          InMemoryTokenStore(initialToken: 'old-token');
      final _CountingSink sink = _CountingSink();
      final _AuthRecordingAdapter adapter = _AuthRecordingAdapter();
      final Dio dio = _dioWithAuth(
        adapter: adapter,
        store: store,
        authEventSink: sink,
      );
      final List<Response<dynamic>> actual = await Future.wait(
        <Future<Response<dynamic>>>[
          for (int i = 0; i < 3; i++) dio.get<dynamic>('secure/$i'),
        ],
      );
      expect(
        actual.every((Response<dynamic> r) => r.statusCode == 401),
        isTrue,
      );
      expect(sink.unauthorizedCount, equals(3));
      dio.close();
    });

    test('attaches bearer token on outgoing requests', () async {
      final InMemoryTokenStore store = InMemoryTokenStore(initialToken: 'abc');
      final _AuthRecordingAdapter adapter = _AuthRecordingAdapter(
        acceptAnyAuthorized: true,
      );
      final Dio dio = _dioWithAuth(adapter: adapter, store: store);
      final Response<dynamic> actual = await dio.get<dynamic>('profile');
      expect(actual.statusCode, equals(200));
      expect(adapter.lastAuthorization, equals('Bearer abc'));
      dio.close();
    });

    test('recovers 401 when Dio throws badResponse (stock validateStatus)',
        () async {
      final InMemoryTokenStore store =
          InMemoryTokenStore(initialToken: 'old-token');
      final _CountingRefresher refresher = _CountingRefresher(
        onRefresh: () async => 'new-token',
      );
      final _AuthRecordingAdapter adapter = _AuthRecordingAdapter();
      final Dio dio = Dio(
        BaseOptions(baseUrl: 'https://example.com/'),
      );
      dio.httpClientAdapter = adapter;
      dio.interceptors.add(
        BearerAuthInterceptor(
          tokenStore: store,
          dio: dio,
          tokenRefresher: refresher,
        ),
      );
      final Response<dynamic> actual = await dio.get<dynamic>('secure/1');
      expect(actual.statusCode, equals(200));
      expect(refresher.refreshCount, equals(1));
      dio.close();
    });
  });
}

Dio _dioWithAuth({
  required _AuthRecordingAdapter adapter,
  required TokenStore store,
  TokenRefresher? refresher,
  AuthEventSink? authEventSink,
}) {
  final Dio dio = Dio(
    BaseOptions(
      baseUrl: 'https://example.com/',
      validateStatus: (int? status) => true,
    ),
  );
  dio.httpClientAdapter = adapter;
  dio.interceptors.add(
    BearerAuthInterceptor(
      tokenStore: store,
      dio: dio,
      tokenRefresher: refresher,
      authEventSink: authEventSink,
    ),
  );
  return dio;
}

final class _CountingRefresher implements TokenRefresher {
  _CountingRefresher({required this.onRefresh});

  final Future<String?> Function() onRefresh;
  int refreshCount = 0;

  @override
  Future<String?> refresh() async {
    refreshCount += 1;
    return onRefresh();
  }
}

final class _CountingSink implements AuthEventSink {
  int unauthorizedCount = 0;

  @override
  Future<void> onUnauthorized() async {
    unauthorizedCount += 1;
  }
}

final class _AuthRecordingAdapter implements HttpClientAdapter {
  _AuthRecordingAdapter({this.acceptAnyAuthorized = false});

  final bool acceptAnyAuthorized;
  int unauthorizedCount = 0;
  int authorizedCount = 0;
  String? lastAuthorization;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final String? authorization =
        options.headers['Authorization']?.toString();
    lastAuthorization = authorization;
    if (acceptAnyAuthorized || authorization == 'Bearer new-token') {
      authorizedCount += 1;
      return _json(
        200,
        <String, Object?>{
          'error': false,
          'data': <String, Object?>{'id': 1, 'name': 'ok'},
        },
      );
    }
    unauthorizedCount += 1;
    return _json(401, <String, Object?>{'message': 'unauthorized'});
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(int statusCode, Object? body) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: <String, List<String>>{
      Headers.contentTypeHeader: <String>[Headers.jsonContentType],
    },
  );
}
