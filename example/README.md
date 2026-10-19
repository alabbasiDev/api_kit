# api_kit example

Live HTTP against [JSONPlaceholder](https://jsonplaceholder.typicode.com/).
That API returns bare JSON (no `error` / `success` wrapper), so every call
uses `EnvelopeSchema.httpOnly()`.

JSONPlaceholder lists are raw arrays. The paginated demo uses
[Rick and Morty characters](https://rickandmortyapi.com/api/character)
(`{ info, results }`) with a custom `PageLocator` and `Decoders.page`.
[DummyJSON products](https://dummyjson.com/products?limit=10&skip=20)
(`{ products, total, skip, limit }`) use the same decoder with
`PageLocator.offsetPath`. `skip` 20 and `limit` 10 decode as page 3.

The home screen is a menu. Each button opens a page that calls one endpoint
and renders that payload.

Copy `lib/core/example_dio.dart` and the feature `data/` file for the API
you are calling. Needs a network. In debug,
`ApiLogInterceptor` prints each request/response (`developer.log`).

```bash
cd example
flutter run
```

| Button                              | Screen              | What you should see                              |
| ----------------------------------- | ------------------- | ------------------------------------------------ |
| GET /posts/1                        | `PostPage`          | Post card (id, user, title, body)                |
| GET /posts?_limit=10                | `PostListPage`      | One card per post                                |
| GET /character?page=1               | `CharacterPage`     | Character rows plus Previous / Next              |
| GET /products?limit=10&skip=20      | `ProductPage`       | Product rows, page 3/20, Previous / Next         |
| GET missing post                    | `MissingPostPage`   | `ApiFailure` + `HttpError` 404                   |
| GET post with errorFlag             | `WrongSchemaPage`   | `ApiContractError` — wrong schema on a real body |

## Chrome works but the app shows "Failed host lookup"

That is **DNS**, not `api_kit`. On some Wi‑Fi networks,
`jsonplaceholder.typicode.com` is blocked at DNS. Chrome often uses
**Secure DNS** (DoH), which bypasses router DNS filtering.

**Try on the phone:**

1. Settings → Network → Private DNS → **Off** (broken DoH blocks all DNS).
2. Or Private DNS → **dns.google** on a network that allows DoH.
3. Wi‑Fi → Modify → DNS manual → **8.8.8.8** / **8.8.4.4**.
4. If DNS FAIL for a host, pick another API base URL or fix router filtering.
