import 'package:dio/dio.dart';

import 'auth_event_sink.dart';
import 'single_flight.dart';
import 'token_refresher.dart';
import 'token_store.dart';

const String _kAuthRetriedExtra = 'api_kit_auth_retried';

/// Attaches a bearer token and performs single-flight refresh on HTTP 401.
///
/// Works with stock Dio (`onError`) and with `validateStatus: (_) => true`
/// (`onResponse`). Concurrent 401s share one [TokenRefresher.refresh] call.
/// The package never navigates; [AuthEventSink] is optional host policy.
final class BearerAuthInterceptor extends Interceptor {
  /// Creates a bearer auth interceptor.
  BearerAuthInterceptor({
    required TokenStore tokenStore,
    required Dio dio,
    TokenRefresher? tokenRefresher,
    AuthEventSink? authEventSink,
    SingleFlight<String?>? refreshFlight,
  })  : _tokenStore = tokenStore,
        _dio = dio,
        _tokenRefresher = tokenRefresher,
        _authEventSink = authEventSink,
        _refreshFlight = refreshFlight ?? SingleFlight<String?>();

  final TokenStore _tokenStore;
  final Dio _dio;
  final TokenRefresher? _tokenRefresher;
  final AuthEventSink? _authEventSink;
  final SingleFlight<String?> _refreshFlight;

  /// Extra key set on request options after one auth replay.
  static const String retriedExtraKey = _kAuthRetriedExtra;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final String? token = await _tokenStore.readAccessToken();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) async {
    if (response.statusCode != 401) {
      handler.next(response);
      return;
    }
    await _recoverUnauthorized(
      requestOptions: response.requestOptions,
      onPassThrough: () => handler.next(response),
      onReplay: handler.resolve,
    );
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.response?.statusCode != 401) {
      handler.next(err);
      return;
    }
    await _recoverUnauthorized(
      requestOptions: err.requestOptions,
      onPassThrough: () => handler.next(err),
      onReplay: handler.resolve,
    );
  }

  Future<void> _recoverUnauthorized({
    required RequestOptions requestOptions,
    required void Function() onPassThrough,
    required void Function(Response<dynamic> replay) onReplay,
  }) async {
    if (requestOptions.extra[_kAuthRetriedExtra] == true) {
      await _emitUnauthorized();
      onPassThrough();
      return;
    }
    final String? requestToken = _readBearerToken(
      requestOptions.headers['Authorization'],
    );
    final String? storeToken = await _tokenStore.readAccessToken();
    if (storeToken != null &&
        storeToken.isNotEmpty &&
        storeToken != requestToken) {
      onReplay(await _replayWithToken(requestOptions, storeToken));
      return;
    }
    final String? newToken = await _refreshOrNull();
    if (newToken == null || newToken.isEmpty) {
      await _emitUnauthorized();
      onPassThrough();
      return;
    }
    onReplay(await _replayWithToken(requestOptions, newToken));
  }

  Future<String?> _refreshOrNull() async {
    final TokenRefresher? refresher = _tokenRefresher;
    if (refresher == null) {
      return null;
    }
    try {
      return await _refreshFlight.run(() async {
        final String? refreshed = await refresher.refresh();
        if (refreshed != null && refreshed.isNotEmpty) {
          await _tokenStore.writeAccessToken(refreshed);
        }
        return refreshed;
      });
    } on Object {
      return null;
    }
  }

  Future<void> _emitUnauthorized() async {
    await _authEventSink?.onUnauthorized();
  }

  Future<Response<dynamic>> _replayWithToken(
    RequestOptions requestOptions,
    String token,
  ) {
    requestOptions.headers['Authorization'] = 'Bearer $token';
    requestOptions.extra[_kAuthRetriedExtra] = true;
    return _dio.fetch<dynamic>(requestOptions);
  }

  String? _readBearerToken(Object? rawHeader) {
    if (rawHeader is! String) {
      return null;
    }
    const String prefix = 'Bearer ';
    if (!rawHeader.startsWith(prefix)) {
      return rawHeader;
    }
    return rawHeader.substring(prefix.length);
  }
}
