# Changelog

All notable changes to this project will be documented in this file.

## [Unreleased]

### Added

- `EnvelopeSchema.errorFlag`, `statusFlag`, and `httpOnly` take field paths
  (`errorPath`, `statusPath`, `dataPath`, `messagePath`, `codePath`,
  `detailsPath`). One segment is a top-level key. `httpOnly` with an empty
  `dataPath` still passes the whole body through. After a non-empty
  `dataPath`, list and page paths start at the extracted value.
- `statusFlag` accepts booleans, `0` / `1`, the strings `true`, `false`,
  `1`, and `0`, whole numbers `200`–`299` and `400`–`599`, and the strings
  `success`, `ok`, `error`, and `fail`. `successValues` and `failureValues`
  add app-specific values such as `"go"` and `1200`.
- `Decoders.list` takes an optional `path`. When set, the array is read from
  the payload root (`data.items` on an `httpOnly` body). Omitting `path`
  still decodes the payload itself as the array. A missing path or a
  non-list value throws `FormatException`.
- `Dio.configureApiKit` stores an `EnvelopeSchema` and `showEndpointOnError`
  on the client. `decodeEnvelope` and `decodeEnvelopePayload` take an
  optional `schema` that overrides it.

### Changed

- **Breaking:** `errorFlag` / `statusFlag` parameters `errorKey`, `statusKey`,
  `dataKey`, `messageKey`, `codeKey`, and `detailsKey` are now path lists
  (`errorPath`, `statusPath`, `dataPath`, `messagePath`, `codePath`,
  `detailsPath`). Calls with no arguments are unchanged.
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
