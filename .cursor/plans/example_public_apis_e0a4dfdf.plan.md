---
name: Example public APIs
overview: Retarget the example app from the GitHub REST API to JSONPlaceholder, and add one Rick and Morty character-page call because JSONPlaceholder has no paginated JSON body.
todos:
  - id: retarget-clients
    content: Replace GitHub Dio client, models, and API methods with JSONPlaceholder plus a Rick and Morty page decoder
    status: completed
  - id: wire-ui
    content: Update home page buttons, startup call, Page status text, and network diagnostics host
    status: completed
  - id: docs-test
    content: Update example README and widget test expectations
    status: completed
isProject: false
---

# Switch the example app to JSONPlaceholder

The example still calls `https://api.github.com/`. The package README already points at JSONPlaceholder; the app does not. Scope stays inside `example/` — no `lib/` changes.

## Why two hosts

[JSONPlaceholder](https://jsonplaceholder.typicode.com/) returns bare JSON, so `EnvelopeSchema.httpOnly()` still fits. It has no paginated body: `?_page` / `?_limit` still return a raw array, and the page metadata lives in headers, which `decodeEnvelope` never sees.

[Rick and Morty characters](https://rickandmortyapi.com/api/character) return `{ info, results }`. `Decoders.page` / `PageLocator` only read Laravel keys (`data`, `current_page`, `last_page`) on one map, and this API has no `current_page` in the body. A custom decoder in the example will map `results` plus `info.pages` / `info.count` and the requested page number into `Page<Character>`. That keeps the demo honest without stretching the Laravel locator.

## Call map

- `GET /posts/1` — object (`PlaceholderPost`), startup call
- `GET /posts?_limit=10` — bare list (`Decoders.list`)
- `GET /posts/0` — HTTP 404 → `HttpError`
- `GET /posts/1` with `EnvelopeSchema.errorFlag()` — `ApiContractError`
- `GET https://rickandmortyapi.com/api/character?page=1` — `Page<Character>`

Dropped, because JSONPlaceholder has no equivalent: `/zen` (plain text) and `/rate_limit`.

## Files

- [example/lib/sample_apis.dart](example/lib/sample_apis.dart) — `createExampleDio` takes a `baseUrl` (default `https://jsonplaceholder.typicode.com/`). Drop the GitHub `Accept` header. Two clients: `PlaceholderDemoApi` and `CharacterDemoApi`.
- [example/lib/models.dart](example/lib/models.dart) — replace `GitHubRepo` / `GitHubIssue` / `GitHubRateLimit` with `PlaceholderPost` (`id`, `title`, `userId`) and `Character` (`id`, `name`, `status`).
- [example/lib/home_page.dart](example/lib/home_page.dart) — wire the new buttons and startup `getPost`. In `describeApiResult`, print a `Page` as page index, item count, `hasMore`, and the first item (today it would print `Instance of 'Page<...>'`).
- [example/lib/network_diagnostics.dart](example/lib/network_diagnostics.dart) — probe `jsonplaceholder.typicode.com` and `GET /posts/1` instead of `/zen`.
- [example/test/widget_test.dart](example/test/widget_test.dart) and [example/README.md](example/README.md) — match the new labels and hosts.

## Risk

[example/README.md](example/README.md) already records that `jsonplaceholder.typicode.com` was DNS-blocked on the SD3 Wi-Fi while GitHub was not. Diagnostics stay so a failed lookup is visible. If that filter is still on, the app will fail the same way until DNS is fixed.