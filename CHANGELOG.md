# Changelog

All notable changes to this project will be documented in this file.

## [Unreleased]

### Added

- `Dio.configureApiKit` stores an `EnvelopeSchema` and `showEndpointOnError`
  on the client. `decodeEnvelope` and `decodeEnvelopePayload` take an
  optional `schema` that overrides it.

### Changed

- **Breaking:** `decodeEnvelope` / `decodeEnvelopePayload` no longer default
  `endpoint` to `unknown`. When omitted, a contract error uses
  `Response.realUri.path`. `showEndpointOnError: false` leaves that path off
  the error unless the call passes `endpoint`.
- **Breaking:** `ApiContractError.endpoint` is `String?` and is omitted from
  `toString` when null. `EnvelopeDecoder` no longer defaults `endpoint` to
  `unknown`.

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

- `PageLocator.offsetPath` derives `currentPage` and `lastPage` from a
  zero-based offset, page size, and total when those page fields are absent
  (DummyJSON `skip` / `limit` / `total`). Laravel locators leave it null.
- Core envelope/result types, `Page` / `PageLocator`, `Decoders`.
- `DioException.toApiError()`, `ApiLogInterceptor`, and optional
  `AuthEventSink` on the auth interceptor.
- README snippets for a host `TokenStore` (secure storage) and a host
  connectivity probe. Those plugins are not package dependencies.
