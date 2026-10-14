---
name: api kit flutter package
overview: Rebuild api_kit from scratch as a single Flutter package at C:\flutter\StudioProjects\my_packages\api_kit, folding the former api_kit_flutter adapters inside it, with an explicit response-envelope contract, a sealed error taxonomy, and single-flight token refresh.
todos:
  - id: phase0-scaffold
    content: "Phase 0: Wipe C:\\flutter\\StudioProjects\\my_packages\\api_kit, recreate as a Flutter package (flutter + dio + meta), add strict analysis_options with flutter_lints, README, CHANGELOG, and a CI workflow running flutter analyze --fatal-infos and flutter test."
    status: completed
  - id: phase1-core
    content: "Phase 1: Implement ApiResult, sealed ApiError, EnvelopeSchema presets (errorFlag/statusFlag/httpOnly/raw/custom), EnvelopeDecoder with strict-mode ApiContractError, Page + PageLocator for both Laravel paginator depths, and Decoders helpers. Test against captured fixtures for login, business error, both paginator shapes, and HTTP 401/422."
    status: completed
  - id: phase2-transport
    content: "Phase 2: Implement the ApiClient interface, DioApiClient, ApiRequest, ApiClientConfig, BodyEncoding (JSON vs multipart FormData), sealed TlsPolicy with certificate pinning and a release-mode assert against allowInvalid, conditional io/web adapters, and idempotency-aware RetryPolicy with jittered exponential backoff. Smoke-test a Flutter web build."
    status: completed
  - id: phase3-auth
    content: "Phase 3: Implement TokenStore, optional TokenRefresher, AuthEventSink, and BearerAuthInterceptor with single-flight refresh. Add a concurrency test proving N simultaneous 401s trigger exactly one refresh and replay all queued requests. No navigation or logout calls inside the package."
    status: completed
  - id: phase4-observe-testing
    content: "Phase 4: Implement ApiLogger and ApiObserver ports with no-op defaults plus central redaction of password/token/authorization, then ship package:api_kit/testing.dart with FakeApiClient, RecordingApiObserver, fixture loading, and a reusable EnvelopeSchema conformance test."
    status: completed
  - id: phase5-flutter-release
    content: "Phase 5: Add the Flutter adapters (AssetCertificates loader, lifecycle-scoped cancellation, InMemoryTokenStore), build the example app porting one real students_parents_app endpoint as a conformance check, write the README secure-storage and connectivity snippets, then tag 0.1.0."
    status: completed
isProject: false
---

# `api_kit` — single Flutter package, clean rebuild

## Decisions locked

- **One package.** `api_kit_flutter` is deleted from the design; its adapters move inside `api_kit`.
- **Flutter package.** Depends on the Flutter SDK. Tests run under `flutter test`.
- **Location.** Wipe and rebuild `C:\flutter\StudioProjects\my_packages\api_kit`.
- **Clean slate.** Nothing from the current partial implementation is carried over.

## What changes versus the previous plan

Dropping the pure-Dart constraint simplifies three things: `kDebugMode` replaces the `diagnostics` config plumbing, `rootBundle` can load pinned certificates directly, and `WidgetsBinding` enables lifecycle-scoped cancellation without a port.

One thing it does **not** simplify: **conditional imports are still required.** `students_parents_app` declares `flutter_web_plugins`, so Flutter web is in play, and `dart:io` cannot be imported unconditionally without breaking a web build. The `src/client/adapter/` split stays.

## Dependency surface — please confirm

You chose "ships the secure-storage and connectivity adapters built in". Dart has no optional dependencies, so **every app that adds `api_kit` also inherits those plugins**, including their native Android/iOS build steps, whether or not it uses them. An app already standardised on Hive or `shared_preferences` would be forced to ship `flutter_secure_storage` alongside it.

My recommendation is a middle path, and it is what the phases below assume unless you say otherwise:

- **Built in, zero extra dependencies:** asset certificate loader (`flutter/services.dart`), lifecycle-scoped cancellation (`flutter/widgets.dart`), `InMemoryTokenStore`.
- **Shipped as ports with a documented ~15-line implementation in the README:** secure-storage `TokenStore`, `ConnectivityProbe`.

That keeps `api_kit` at `flutter` + `dio` + `meta` and still gives you one package. Say the word if you want the plugins bundled instead and I will add them in Phase 5.

## Architecture

```mermaid
graph TB
  subgraph kit [api_kit - one Flutter package]
    subgraph core [Core - no Flutter imports]
      ApiResult["ApiResult - sealed"]
      ApiError["ApiError - sealed"]
      EnvelopeSchema
      EnvelopeDecoder
      PageLocator
      Decoders
    end
    subgraph transport [Transport]
      ApiClient["ApiClient - interface"]
      DioApiClient
      RetryPolicy
      TlsPolicy
    end
    subgraph auth [Auth]
      TokenStore
      BearerAuthInterceptor
      SingleFlightRefresh
      AuthEventSink
    end
    subgraph glue [Flutter adapters]
      AssetCertLoader
      LifecycleCancel
      InMemoryTokenStore
    end
  end
  DioApiClient --> EnvelopeDecoder
  DioApiClient --> RetryPolicy
  DioApiClient --> BearerAuthInterceptor
  BearerAuthInterceptor --> SingleFlightRefresh
  BearerAuthInterceptor --> TokenStore
  DioApiClient --> TlsPolicy
  TlsPolicy --> AssetCertLoader
```

The `core` layer imports nothing from Flutter even though the package is a Flutter package. That keeps envelope and decoding logic testable in isolation and leaves the door open to splitting it out later without a rewrite.

## Package layout

```
api_kit/
  pubspec.yaml            # flutter, dio, meta; dev: flutter_test, flutter_lints
  analysis_options.yaml   # flutter_lints + strict-casts/inference/raw-types
  lib/
    api_kit.dart          # public barrel - does NOT re-export dio
    testing.dart          # FakeApiClient, fixtures, schema conformance
    src/
      result/    api_result.dart
      error/     api_error.dart
      envelope/  envelope_schema.dart, envelope_decoder.dart,
                 envelope_payload.dart, api_contract_error.dart
      page/      page.dart              # Page + PageLocator
      decode/    decoders.dart
      client/    api_client.dart, dio_api_client.dart, api_client_config.dart,
                 api_request.dart, body_encoding.dart, http_method.dart,
                 tls_policy.dart, adapter/{create_adapter,_io,_web,_stub}.dart
      retry/     retry_policy.dart
      auth/      token_store.dart, token_refresher.dart, auth_event_sink.dart,
                 bearer_auth_interceptor.dart, single_flight.dart
      providers/ header_provider.dart, query_provider.dart, connectivity_probe.dart
      observe/   api_logger.dart, api_observer.dart, redactor.dart
      flutter/   asset_certificates.dart, lifecycle_cancellation.dart
  test/
    fixtures/               # real captured JSON from the three e-school apps
  example/
```

## Contract, restated from the backend survey

The three e-school apps agreed on this, and it drives the default preset:

- Success and failure are signalled by an `error` boolean, **not** by HTTP status. Business failures arrive as HTTP 200 with `error: true`.
- Keys observed: `error`, `message`, `code`, `details`, `data`, `token`.
- `token` sits at the top level next to `data` on login, so `EnvelopePayload.extras` must retain unconsumed siblings.
- Laravel paginator appears at two depths: envelope `data` *is* the paginator, or the paginator sits one level deeper. Hence `PageLocator.laravelFlat()` and `PageLocator.laravelNested()`.
- No refresh token exists in any app, so `TokenRefresher` is nullable and refresh is opt-in.

Envelope keys are configurable per client and overridable per request:

```dart
final client = DioApiClient(config: ApiClientConfig(
  baseUrl: 'https://abjad.kitsysco.com/api/',
  schema: EnvelopeSchema.errorFlag(),        // default for all calls
));

await client.send(
  ApiRequest.get('odd/endpoint',
    envelope: EnvelopeSchema.errorFlag(dataKey: 'result')),  // this call only
  decode: Decoders.object(MyModel.fromJson),
);
```

## Phases

Each phase ends with `flutter analyze` clean and `flutter test` green, then stops for your review.

- **Phase 0** — wipe the directory, `flutter create --template=package`, pubspec, strict `analysis_options.yaml`, README, CHANGELOG, GitHub Actions running `flutter analyze --fatal-infos` and `flutter test`.
- **Phase 1** — `ApiResult`, sealed `ApiError`, `EnvelopeSchema` presets (`errorFlag`, `statusFlag`, `httpOnly`, `raw`, `custom`), `EnvelopeDecoder` with strict-mode `ApiContractError`, `Page` + `PageLocator`, `Decoders`. Tests driven by captured fixtures covering login, business error, both paginator depths, and HTTP 401/422.
- **Phase 2** — `ApiClient` interface, `DioApiClient`, `ApiRequest`, `ApiClientConfig`, `BodyEncoding` (JSON vs multipart, since the sibling apps post `FormData`), sealed `TlsPolicy` with pinning and a release-mode assert against `allowInvalid`, conditional web/io adapters, and idempotency-aware `RetryPolicy` with jittered backoff.
- **Phase 3** — `TokenStore`, optional `TokenRefresher`, `AuthEventSink`, and `BearerAuthInterceptor` with single-flight refresh. Concurrency test proving N simultaneous 401s trigger exactly one refresh and replay all queued requests. No navigation or logout inside the package.
- **Phase 4** — `ApiLogger` and `ApiObserver` with no-op defaults, central redaction of `password`/`token`/`authorization`, and `package:api_kit/testing.dart` with `FakeApiClient`, `RecordingApiObserver`, fixture loading, and a reusable schema conformance test.
- **Phase 5** — Flutter adapters (`AssetCertificates`, lifecycle cancellation, `InMemoryTokenStore`), example app, README with the secure-storage and connectivity snippets, then tag `0.1.0`.

## Risks

- **Bundled-plugin decision above** is the one open item; it changes Phase 5 and the dependency surface of every consuming app.
- **Flutter web** must be smoke-tested at the end of Phase 2, since the conditional adapter is the single point where a web build can break and nothing else in the package will catch it.
- **`flutter test` is slower than `dart test`**, which is the price of the single-package choice. Keeping `src/` core free of Flutter imports means that if the wait becomes annoying, the core can be lifted into a sibling package later without touching call sites.
- **The package has no dogfooding consumer** while it is built for future apps only. Phase 5 should port one real endpoint from `students_parents_app` into the example app as a conformance check, without modifying that app.