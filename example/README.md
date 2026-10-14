# api_kit example

Live HTTP against [JSONPlaceholder](https://jsonplaceholder.typicode.com/).
That API returns bare JSON (no `error` / `success` wrapper), so every call
uses `EnvelopeSchema.httpOnly()`.

JSONPlaceholder lists are raw arrays. The paginated demo uses
[Rick and Morty characters](https://rickandmortyapi.com/api/character)
(`{ info, results }`) with a custom decoder into `Page`.

Copy `sample_apis.dart`. Needs a network. In debug,
`ApiLogInterceptor` prints each request/response (`developer.log`).

```bash
cd example
flutter run
```

| Button                              | What you should see                              |
| ----------------------------------- | ------------------------------------------------ |
| GET /posts/1                        | `ApiSuccess` + post metadata                     |
| GET /posts?_limit=10                | `ApiSuccess` + post list                         |
| GET /character?page=1               | `ApiSuccess` + `Page` of characters              |
| GET missing post                    | `ApiFailure` + `HttpError` 404                   |
| GET post with errorFlag             | `ApiContractError` — wrong schema on a real body |

On launch the app auto-runs **network diagnostics** (DNS / raw HTTP / Dio) and
one live API call.

## Chrome works but the app shows "Failed host lookup"

That is **DNS**, not `api_kit`. On some Wi‑Fi networks,
`jsonplaceholder.typicode.com` is blocked at DNS. Chrome often uses
**Secure DNS** (DoH), which bypasses router DNS filtering.

**Try on the phone:**

1. Settings → Network → Private DNS → **Off** (broken DoH blocks all DNS).
2. Or Private DNS → **dns.google** on a network that allows DoH.
3. Wi‑Fi → Modify → DNS manual → **8.8.8.8** / **8.8.4.4**.
4. Tap **Run network diagnostics** — if DNS FAIL for a host, pick another API
   base URL or fix router filtering.
