---
name: perceived-performance
description: How to make a UI feel fast while it waits on the network (loading states, skeletons, images, button feedback, optimistic updates, refetching lists). Apply automatically, without being asked, whenever you add or change a loading state or spinner, data fetching in a component, an <img> or media embed, a button that triggers a request, a like/save/toggle/delete/rename action, a form submit, or code that reloads or refetches a list or page.
paths: ["**/*.tsx", "**/*.jsx", "**/*.ts", "**/*.js", "**/*.vue", "**/*.svelte", "**/*.astro", "**/*.html", "**/*.css", "**/*.scss"]
---

# Perceived performance

People don't measure load time, they feel it. With the same 1.2-second load, one app feels cheap and another feels premium, and the only difference is what's on screen during the wait. Six rules. Apply each one whenever its situation comes up, without announcing it.

## 1. Skeletons, not spinners, for content that's loading

A spinner says "wait" and hides what's coming. A skeleton draws the layout that's about to appear (same boxes, same sizes, same spacing), so the page looks almost ready and nothing moves when the data arrives:

```tsx
if (isLoading) return <CardSkeleton />;   // not: <Spinner />
```

```css
.skeleton { background: var(--muted); border-radius: 6px; animation: pulse 1.5s ease-in-out infinite; }
@keyframes pulse { 50% { opacity: 0.5; } }
@media (prefers-reduced-motion: reduce) { .skeleton { animation: none; } }
```

- Make the skeleton match the real component's dimensions: line heights, avatar size, number of rows. A skeleton that doesn't match causes a jump of its own.
- Mark the region `aria-busy="true"` while it loads, and hide the placeholder shapes with `aria-hidden="true"`.
- Don't flash a skeleton for a fast response. Show it only if loading takes longer than ~150–200ms.
- Spinners are still right *inside* a control that's working (rule 4) and for short actions that have no content shape. For long jobs with known progress, use a progress bar.

## 2. Reserve space for images and late content so nothing jumps

Anything that loads after the text (images, video, embeds, ads, banners) must have its box sized before it arrives. Otherwise the page shifts while someone is reading or about to tap:

```html
<img src="/hero.jpg" width="1200" height="630" alt="…" />   <!-- the browser keeps the ratio -->
```

```css
img { max-width: 100%; height: auto; }
.video-embed { aspect-ratio: 16 / 9; width: 100%; }
.banner-slot { min-height: 64px; }   /* space for content that appears later */
```

Always set `width`/`height` (or `aspect-ratio`) on `<img>`, `<video>` and `<iframe>`. Framework image components (`next/image`, `@nuxt/image`, Astro `<Image>`) need the dimensions too, or `fill` inside a sized parent. Don't insert content above what the user is looking at once the page has rendered, unless they asked for it.

## 3. Blur-up images: a placeholder first, then fade in the real image

A blank box that suddenly fills feels slow. Show a tiny blurred version (or the dominant colour) straight away and fade in the full image over it once it has loaded:

```tsx
<div className="img-wrap" style={{ backgroundImage: `url(${tinyDataUrl})` }}>
  <img src={src} width={w} height={h} alt={alt} loading="lazy" decoding="async"
       onLoad={(e) => e.currentTarget.classList.add("loaded")} />
</div>
```

```css
.img-wrap { background-size: cover; }
.img-wrap img { opacity: 0; transition: opacity 300ms ease-out; }
.img-wrap img.loaded { opacity: 1; }
```

- Generate the placeholder at build or upload time (a ~20px wide base64 image, BlurHash/ThumbHash, or one colour). With `next/image`, use `placeholder="blur"` and `blurDataURL`.
- Use `loading="lazy"` for images below the fold. Never lazy-load the main above-the-fold image. Give that one `fetchpriority="high"` instead.
- If the image may already be in the cache, check `img.complete` on mount so it doesn't stay invisible waiting for an `onLoad` that has already fired.

## 4. Buttons react the moment they're tapped

Feedback must not wait for the server. On press, the button responds right away (see the `ui-animation` skill for the press scale). On click, it immediately shows that it's working and stops a second submit:

```tsx
<button onClick={save} disabled={isPending} aria-busy={isPending}>
  {isPending ? <><Spinner size="sm" /> Saving…</> : "Save"}
</button>
```

- Keep the button's width fixed while pending so the label change doesn't resize it.
- With `<form action>` in React, use `useFormStatus().pending`. With TanStack Query, use `mutation.isPending`.
- Add `touch-action: manipulation` on tap targets so mobile browsers don't wait to check for a double-tap zoom.

## 5. Optimistic UI: show the result before the server answers

For actions that almost always succeed (like, star, follow, toggle, rename, reorder, delete with undo), update the screen first, send the request in the background, and roll back with a message if it fails:

```tsx
// React 19
const [optimisticLiked, setOptimisticLiked] = useOptimistic(liked);
async function toggle() {
  startTransition(async () => {
    setOptimisticLiked(!optimisticLiked);
    try {
      await toggleLike(postId);      // a Server Action that revalidates, so `liked` catches up
    } catch {
      toast.error("Couldn't save. Try again.");  // when the transition ends it shows `liked` again
    }
  });
}
```

```ts
// TanStack Query
useMutation({
  mutationFn: toggleLike,
  onMutate: async (id) => {
    await queryClient.cancelQueries({ queryKey: ["post", id] });
    const previous = queryClient.getQueryData(["post", id]);
    queryClient.setQueryData(["post", id], (p) => ({ ...p, liked: !p.liked }));
    return { previous };
  },
  onError: (_err, id, ctx) => { queryClient.setQueryData(["post", id], ctx.previous); toast.error("Couldn't save. Try again."); },
  onSettled: (_d, _e, id) => queryClient.invalidateQueries({ queryKey: ["post", id] }),
});
```

(SWR uses `mutate(key, fn, { optimisticData, rollbackOnError: true })`.) Always handle the failure: put the old state back *and* tell the user. Don't be optimistic about things that can't be quietly undone or that often fail: payments, sending messages to other people, irreversible deletes, or validation only the server can do.

## 6. Update the item, not the whole page

After a change, patch the data that changed. Don't reload the page, refetch everything behind a full-screen loader, or remount the list:

```ts
// after the server returns the updated todo
queryClient.setQueryData(["todos"], (todos) => todos.map((t) => (t.id === updated.id ? updated : t)));
// not: window.location.reload()  /  router.refresh() for one row  /  setTodos(null) then refetch
```

- When refetching (new filter, next page, background refresh), keep the old data on screen and show a light inline indicator. In TanStack Query, use `placeholderData: keepPreviousData`. In React, use `useTransition` so the current UI stays while the next one loads.
- Give list items stable keys (`key={item.id}`, never the index) so only the changed row re-renders and scroll position, focus and input text are kept.
- Insert new items in place (with a short entrance, see the `ui-animation` skill) instead of re-rendering the whole list.

## Always

- These rules change what people see during the wait. They don't replace making the request itself fast. Still avoid request waterfalls and oversized payloads.
- Every loading state needs an error state, and every optimistic update needs a rollback.
- Respect `prefers-reduced-motion`: keep the skeleton and the fade, drop the pulse and any movement.
