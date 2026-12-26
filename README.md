# api_kit

Envelope decoding and a sealed error taxonomy **on top of Dio**. Apps keep calling `dio.get` / `dio.post`.

## Quick start

```dart
final dio = Dio(BaseOptions(baseUrl: 'https://example.com/api/'));
dio.configureApiKit(
  schema: EnvelopeSchema.errorFlag(), // or statusFlag / httpOnly / custom
);
dio.interceptors.add(ApiLogInterceptor()); // no-op in release
dio.interceptors.add(
  BearerAuthInterceptor(tokenStore: InMemoryTokenStore(), dio: dio),
);

final ApiResult<Student> result = await dio.get('students').decodeEnvelope(
  decode: Decoders.object(Student.fromJson),
);
```

Nested list on an `httpOnly` body (`{ "data": { "items": [ ... ] } }`):

```dart
final ApiResult<List<Specialty>> specialties =
    await dio.get('specialties').decodeEnvelope(
  decode: Decoders.list(
    Specialty.fromJson,
    path: const ['data', 'items'],
  ),
);
```

Omit `path` when the payload itself is the array. A missing path or a
value that is not a list throws `FormatException`.

The same body with `data` peeled by the schema uses a path that starts at
the extracted value. An omitted `httpOnly` `detailsPath` still checks
`details`, then `errors`, then `fields`.

```dart
dio.configureApiKit(
  schema: EnvelopeSchema.httpOnly(dataPath: const ['data']),
);
final ApiResult<List<Specialty>> specialties =
    await dio.get('specialties').decodeEnvelope(
  decode: Decoders.list(
    Specialty.fromJson,
    path: const ['items'],
  ),
);
```

`statusFlag` reads a JSON status. Built-in success values are `true`, `1`,
`201`, `"true"`, `"1"`, `"201"`, `"success"`, and `"ok"`. Pass
`successValues` and `failureValues` for app-specific tokens. Those lists
are optional. The built-in values still apply when they are omitted.

```dart
EnvelopeSchema.statusFlag(
  statusPath: const ['status'],
  dataPath: const ['data'],
  successValues: const <Object>['go', 1200],
  failureValues: const <Object>['stop', 1300],
);
```

`errorFlag` reads a boolean error field. Paths can be nested. `true` and
`1` mean failure. `false` and `0` mean success.

```dart
EnvelopeSchema.errorFlag(
  errorPath: const ['error'],
  dataPath: const ['payload', 'user'],
  messagePath: const ['error', 'message'],
  codePath: const ['error', 'code'],
  detailsPath: const ['error', 'fields'],
);
```

Login extras (`token` beside `data`):

```dart
final ApiResult<Login> login =
    await dio.post('auth/login', data: body).decodeEnvelopePayload(
  decode: (EnvelopePayload payload) {
    final user = Decoders.object(User.fromJson)(payload.data);
    return Login(user: user, token: payload.extras['token']! as String);
  },
);
```

Pick a schema per app with `configureApiKit`, or pass `schema` on an odd
endpoint. Set `showEndpointOnError: false` to leave the request path off
contract errors. The kit does not guess `error` vs `success`.

Runnable call sites against JSONPlaceholder:
`example/lib/features/posts/data/placeholder_demo_api.dart` (`cd example && flutter run`).

`InMemoryTokenStore` is for tests and short-lived sessions. Production
apps own persistence.

## Secure storage `TokenStore` (host-owned)

This package does **not** depend on `flutter_secure_storage`. Drop this
into the app:

```dart
import 'package:api_kit/api_kit.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

final class SecureTokenStore implements TokenStore {
  SecureTokenStore({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const String _key = 'api_kit.access_token';
  final FlutterSecureStorage _storage;

  @override
  Future<String?> readAccessToken() => _storage.read(key: _key);

  @override
  Future<void> writeAccessToken(String token) =>
      _storage.write(key: _key, value: token);

  @override
  Future<void> clearAccessToken() => _storage.delete(key: _key);
}
```

## Connectivity (host-owned)

This package does **not** depend on `connectivity_plus`. Probe before
you call Dio, in the app:

```dart
import 'package:connectivity_plus/connectivity_plus.dart';

final class PlusConnectivityProbe {
  PlusConnectivityProbe({Connectivity? connectivity})
      : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  Future<bool> get isConnected async {
    final List<ConnectivityResult> results =
        await _connectivity.checkConnectivity();
    return results.any(
      (ConnectivityResult result) => result != ConnectivityResult.none,
    );
  }
}
```

```dart
if (!await probe.isConnected) {
  return const ApiFailure<Student>(
    NetworkUnavailable(message: 'No network connectivity'),
  );
}
final ApiResult<Student> result = await dio.get('students').decodeEnvelope(
  decode: Decoders.object(Student.fromJson),
);
```

## What this package is not

It is not a second HTTP client. Timeouts, FormData, cancel tokens, and
logging stay on Dio. Secure storage and connectivity stay in the app so
other projects are not forced to take those plugins.

## Development

```bash
flutter pub get
flutter analyze --fatal-infos
flutter test
```
