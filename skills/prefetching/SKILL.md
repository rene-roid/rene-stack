---
name: prefetching
description: How to load content before it's needed where that actually pays off, and how to cancel or ignore requests and cached data that are out of date. Apply automatically, without being asked, whenever you add or change links or navigation, tabs, pagination, infinite scroll, a list that opens a detail view, a multi-step flow, search-as-you-type or filters, a fetch in an effect or component, query/cache options (staleTime, revalidate, SWR), or a mutation that changes data already loaded elsewhere.
paths: ["**/*.tsx", "**/*.jsx", "**/*.ts", "**/*.js", "**/*.vue", "**/*.svelte", "**/*.astro", "**/*.html"]
---

# Prefetching without stale requests

The fastest load is the one that finished before the click. Prefetch the thing the user is about to open, and nothing else. The other half is cleanup: when the user moves on, the old request must not keep running, overwrite newer data, or sit in the cache as if it were still true.

Apply all of these without announcing them. Use the project's router and data library first. Don't add a second cache next to one that already exists.

## 1. Prefetch only where the next step is likely

| Situation | Prefetch | When |
|---|---|---|
| Link or row that opens a detail page | Its route code and main query | Hover for ~80ms, keyboard focus, or `pointerdown` on touch |
| Pagination | The next page only | Once the current page has loaded |
| Infinite scroll | The next batch | When the end is about one screen away (`IntersectionObserver` with `rootMargin`) |
| Tabs, or a heavy modal/editor | Its data and lazy chunk | Hover or focus on the trigger |
| Wizard, checkout, onboarding | The next step | When the current step is shown, or becomes valid |
| Main nav, one obvious call to action | The route code | When it's visible and the browser is idle |

Don't prefetch:

- every row of a long list just because it's visible. That's 50 requests for one click. Use hover/focus there.
- large media, exports or expensive queries (reports, AI calls, metered APIs).
- rarely opened pages (settings, legal), or data that must be exact when it's seen (balance, stock at checkout).
- **anything with a side effect.** Prefetch only safe `GET`s, never `/logout`, "mark as read" or one-time links. If a GET changes something, fix the endpoint.

Before adding one, name the click it speeds up. If you can't, leave it out. Fix a slow or waterfalling request first, since prefetching only hides it.

## 2. Prefetch on intent, into the cache the page reads

The prefetch and the page must share one key and one fetcher. If they differ, you've paid for two requests and saved nothing:

```tsx
// TanStack Query: one definition, used by both sides
export const productQuery = (id: string) => queryOptions({
  queryKey: ["product", id],
  queryFn: ({ signal }) => getJson<Product>(`/api/products/${id}`, signal),
  staleTime: 30_000,
});

function ProductLink({ id, children }: { id: string; children: React.ReactNode }) {
  const queryClient = useQueryClient();
  const timer = useRef<number | undefined>(undefined);
  const prefetch = () => void queryClient.prefetchQuery(productQuery(id));
  const cancel = () => window.clearTimeout(timer.current);
  useEffect(() => cancel, []);

  return (
    <Link
      to={`/products/${id}`}
      onPointerEnter={(e) => { if (e.pointerType === "mouse") timer.current = window.setTimeout(prefetch, 80); }}
      onPointerLeave={cancel}
      onPointerDown={prefetch}
      onFocus={prefetch}
    >
      {children}
    </Link>
  );
}

// on the product page
const { data } = useQuery(productQuery(id));
```

- **Set a `staleTime`.** With TanStack's default of `0`, the page refetches as soon as it mounts and the prefetch only saves the skeleton.
- The short delay stops a mouse crossing a list from firing a request per row.
- A failed prefetch is silent. No toast, no error state. The real load on click handles errors.
- Prefetching must never be required. The page still loads by itself on a direct visit.

Built-in options, which beat writing your own:

| Stack | Use |
|---|---|
| Next.js | `<Link>` already prefetches visible links (production only). In long lists use `prefetch={false}` with `router.prefetch(href)` on hover/focus |
| React Router (framework mode) | `<Link prefetch="intent">` |
| TanStack Router | `defaultPreload: "intent"`. With TanStack Query, also `defaultPreloadStaleTime: 0` so Query decides freshness |
| SvelteKit | `data-sveltekit-preload-data="hover"` |
| Nuxt | `<NuxtLink>` prefetches visible links. Use `prefetch-on="interaction"` in long lists |
| Astro | `prefetch: true` in the config, then `data-astro-prefetch` on the links that matter |
| SWR | `preload(key, fetcher)` |
| Lazy component | Keep the import in a function, `const load = () => import("./Editor")`, for both `lazy(load)` and `onPointerEnter={load}` |
| Multi-page site | Speculation Rules, below. Browsers without support ignore them |

```html
<script type="speculationrules">
{ "prefetch": [{ "where": { "and": [
    { "href_matches": "/products/*" },
    { "not": { "selector_matches": "[data-no-prefetch]" } }
  ] }, "eagerness": "moderate" }] }
</script>
```

`<link rel="preload">` is for something **this** page needs soon (hero image, main font). `rel="prefetch"` is for the **next** page. Preloading things that aren't used right away slows down the current page.

## 3. Respect the connection

Skip speculative prefetches when the user is saving data or on a slow network. The normal load on click still runs:

```ts
export function canPrefetch() {
  const c = (navigator as any).connection;   // missing in Safari and Firefox: allow
  return !c?.saveData && !/2g/.test(c?.effectiveType ?? "");
}
```

Current-page requests come first. Start idle prefetches after the main content has loaded, two or three at a time at most, with `priority: "low"` on raw `fetch` calls.

## 4. Cancel requests nobody is waiting for

When the search text, filter, id or route changes, the previous request is stale. Without cleanup, a slow old response can land after the new one and show the wrong results. Pass a signal all the way down to `fetch`:

```ts
export async function getJson<T>(url: string, signal?: AbortSignal): Promise<T> {
  const res = await fetch(url, { signal });
  if (!res.ok) throw new Error(`HTTP ${res.status}`);
  return res.json();
}
```

```tsx
useEffect(() => {
  const controller = new AbortController();
  setStatus("loading");
  getJson<Result[]>(`/api/search?q=${encodeURIComponent(query)}`, controller.signal)
    .then((data) => { setResults(data); setStatus("done"); })
    .catch(() => { if (!controller.signal.aborted) setStatus("error"); });   // aborted isn't an error
  return () => controller.abort();
}, [query]);
```

- **Don't reset loading in a bare `finally`.** The cancelled request would hide the loading state of the one that replaced it. Check `signal.aborted` first.
- TanStack Query passes `signal` to `queryFn`, but it only cancels the network request if you use it. Put every input (`query`, filters, page) in the `queryKey`, so an old response can't land under the new one.
- Debounce typing by ~200–300ms **and** cancel. Debouncing alone doesn't fix responses arriving out of order.
- If the call can't be aborted (an SDK, a shared promise), use a counter and ignore any response that isn't the latest.
- Add a timeout where a hang is possible: `AbortSignal.any([signal, AbortSignal.timeout(10_000)])`. A timeout *is* an error, so show it.
- **Don't abort writes to "undo" them.** The server may already have saved. Let a `POST`/`PATCH`/`DELETE` finish, then refetch.
- When the mouse leaves a link, cancel the timer. Let a prefetch that has already started finish, since the page or another component may be sharing it.

## 5. Don't keep stale data

Every prefetched or cached item needs an answer to "how long is this true?" and "what makes it wrong?":

| Data | Fresh for |
|---|---|
| Reference data (countries, categories, plans) | Minutes to hours |
| Content pages, profiles, product details | 30s to 5min |
| Lists other people edit, notifications | 0 to 30s, refetch on window focus |
| Balance, stock, permissions | 0: always check, and the server decides |

These are starting points. Use what the product needs.

- **A mutation invalidates everything it touched**, including prefetched pages nobody has opened yet: the item, the lists that contain it, and any counts.

```ts
onSuccess: (updated) => {
  queryClient.setQueryData(["product", updated.id], updated);
  return queryClient.invalidateQueries({ queryKey: ["products"] });   // every page and filter of the list
},
// after a delete: queryClient.removeQueries({ queryKey: ["product", id] })
```

- When data is past its fresh time, show it straight away and refetch in the background. Don't go back to a skeleton. The exception is the last row of the table, where an old value could mislead: wait for the fresh one.
- **Clear the cache on logout and account switch** (`queryClient.clear()`), and put the user or tenant id in keys that depend on it. One user must never see another's prefetched data.
- Clear out what isn't used. Libraries do this (`gcTime`), but a hand-written `Map` needs an age and a size limit.
- Send personal responses with `Cache-Control: private` or `no-store`, so a CDN never shares them.

## Without a library

A small cache with the same rules: it shares in-flight requests, expires, forgets failures, and has a size limit.

```js
const FRESH_MS = 30_000, MAX_ENTRIES = 50;
const cache = new Map();                                  // url -> { promise, at }

export function load(url, options) {
  const hit = cache.get(url);
  if (hit && Date.now() - hit.at < FRESH_MS) return hit.promise;

  const promise = fetch(url, options).then((res) => {
    if (!res.ok) throw new Error(`HTTP ${res.status}`);
    return res.json();
  });
  const entry = { promise, at: Date.now() };
  cache.delete(url);                                      // re-adding moves it to the newest place
  cache.set(url, entry);
  if (cache.size > MAX_ENTRIES) cache.delete(cache.keys().next().value);
  promise.catch(() => { if (cache.get(url) === entry) cache.delete(url); });
  return promise;
}

export const prefetch = (url) => { if (canPrefetch()) load(url, { priority: "low" }).catch(() => {}); };

export function invalidate(prefix = "") {                 // no argument: clear everything (logout)
  for (const url of cache.keys()) if (url.startsWith(prefix)) cache.delete(url);
}

// Requests are shared, so ignore an outdated answer instead of aborting it. Use one per view.
export function latestOnly() {
  let current = 0;
  return async (promise, onData, onError) => {
    const id = ++current;
    try {
      const data = await promise;
      if (id === current) onData(data);
    } catch (error) {
      if (id === current) onError(error);
    }
  };
}
```

## Before finishing

Check in the Network panel, on a production build if the framework only prefetches there:

- Hover then click makes **one** request, not two.
- Moving the mouse quickly down a list makes none.
- Typing fast shows the old requests as `(canceled)`, and the results match the final text.
- After an edit, going back to the list shows the new value.

For what's on screen while something still has to load, follow the **perceived-performance** skill.
