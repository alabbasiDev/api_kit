# Changelog

All notable changes to this project will be documented in this file.

## [0.1.0] - 2026-08-20

### Changed

- Slim-down: Dio stays the HTTP client. Apps call `dio.get` / `dio.post` and
  decode with `decodeEnvelope` / `decodeEnvelopePayload`.
- `BearerAuthInterceptor` attaches to a normal `Dio` and recovers HTTP 401
  from both `onResponse` and `onError`.
- **Breaking:** `PageLocator` fields are paths from the payload root
  (`itemsPath`, `currentPagePath`, `lastPagePath`, and the optional paths).
  Dropped `pathToPaginator`, the `*Key` fields, and `locatePaginator`.
  `Decoders.page` takes an optional `currentPage` used when that path is
  absent. `PageLocator.laravelFlat` and `PageLocator.laravelNested` are
  unchanged call sites.

### Removed

- `DioApiClient`, `ApiRequest`, `ApiClientConfig`, TLS adapters, `RetryPolicy`,
  observer/logger ports, and `FakeApiClient`.

### Added

- Core envelope/result types, `Page` / `PageLocator`, `Decoders`.
- `DioException.toApiError()`, `ApiLogInterceptor`, and optional
  `AuthEventSink` on the auth interceptor.
- README snippets for a host `TokenStore` (secure storage) and a host
  connectivity probe. Those plugins are not package dependencies.
