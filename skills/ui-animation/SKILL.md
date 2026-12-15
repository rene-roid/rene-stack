---
name: ui-animation
description: How to animate UI so it feels responsive and polished (entrances, press feedback, error shakes, steppers, accordions, toasts, theme switches, tooltips, drag/flick release, carousels). Apply automatically, without being asked, whenever you add or change a CSS transition, @keyframes, animation library call (Motion/Framer Motion, GSAP, react-spring, Web Animations API), hover/active state, modal/popover/dropdown entrance, accordion or collapsible, multi-step flow, toast, theme toggle, tooltip, draggable or carousel.
paths: ["**/*.css", "**/*.scss", "**/*.sass", "**/*.less", "**/*.tsx", "**/*.jsx", "**/*.ts", "**/*.js", "**/*.vue", "**/*.svelte", "**/*.astro", "**/*.html"]
---

# UI animation

Ten rules. Apply each one whenever its situation comes up, without announcing it.

## 1. Entrances start from scale 0.97, never 0

Scaling from 0 looks like the element is exploding out of a point. Start almost full size and fade in:

```css
@keyframes enter { from { opacity: 0; scale: 0.97; } }
.dialog { animation: enter 250ms cubic-bezier(0.32, 0.72, 0, 1); }
```

For popovers and dropdowns, set `transform-origin` toward the trigger (Radix exposes `var(--radix-popover-content-transform-origin)` and similar) so they grow out of what opened them.

## 2. Buttons scale to 0.97 while pressed

```css
button { transition: scale 150ms ease-out; }
button:active { scale: 0.97; }
```

Use the individual `scale` property so it doesn't fight with other `transform`s. Only apply it to things you press, not to text inputs.

## 3. Wrong input: shake as well as turning red

Colour alone is easy to miss. A short, decaying horizontal shake is unmistakable:

```css
@keyframes shake {
  0%, 100% { translate: 0; }
  16% { translate: -10px; } 33% { translate: 10px; }
  50% { translate: -6px; }  66% { translate: 6px; }
  83% { translate: -3px; }
}
.field.error { animation: shake 360ms ease-out; border-color: var(--danger); }
```

To shake again on a second failed attempt, remove the class, force a reflow (`void el.offsetWidth`) and add it back. Keep the accessible part too: `aria-invalid="true"` and an error message tied to the field with `aria-describedby`.

## 4. Steppers slide in the direction of travel, not crossfade

A crossfade hides where you're going. Going **forward**, the new step enters from the right and the old one leaves to the left. Going **back**, it's mirrored:

```css
.step { transition: translate 350ms cubic-bezier(0.77, 0, 0.175, 1); }
.next .enter, .back .exit { translate: 100%; }
.next .exit, .back .enter { translate: -100%; }
```

Track the direction in state (`"next" | "back"`) and put it on the container. Use the same idea for tabs, carousels and routed wizard pages. Mirror it for right-to-left layouts.

## 5. Accordions: animate `height: auto`

`height: auto` normally snaps because the browser can't interpolate to a keyword. Opt in once:

```css
:root { interpolate-size: allow-keywords; }
.answer { height: 0; overflow: clip; transition: height 250ms cubic-bezier(0.77, 0, 0.175, 1); }
.open .answer { height: auto; }
```

`interpolate-size` is not supported in every browser yet. Where it's missing, it simply snaps, which is fine. If smooth opening must work everywhere, use the grid trick instead: `display: grid; grid-template-rows: 0fr → 1fr` with `transition: grid-template-rows`, and an inner wrapper with `overflow: hidden`.

## 6. Move things with `transform`, never `top`/`left`

Animating `top`, `left`, `width`, `margin` and similar forces layout and paint on every frame, so it stutters. `transform`/`translate`/`scale`/`opacity` run on the compositor:

```css
.toast { transition: translate 300ms cubic-bezier(0.32, 0.72, 0, 1); }
.toast.hidden { translate: 100% 0; }   /* not: left: 100vw */
```

## 7. Theme switches: disable transitions during the switch

Changing the theme changes every colour at once, so every `transition: background/color` fires together and the page flickers. Turn transitions off for the moment of the switch:

```css
.theme-switching * { transition: none !important; }
```

```js
const root = document.documentElement;
root.classList.add("theme-switching");
root.dataset.theme = next;                 // apply the new theme
getComputedStyle(root).color;              // flush styles with transitions off
requestAnimationFrame(() => root.classList.remove("theme-switching"));
```

With `next-themes`, just pass `disableTransitionOnChange`.

## 8. Tooltips: delay only the first one

Waiting for every tooltip in a toolbar feels slow. Delay the first one, then show the rest instantly while the user is scanning:

```tsx
<Tooltip.Provider delayDuration={600} skipDelayDuration={300}>
```

(Radix's names. Other libraries call it a "warmup"/"group" delay. Without a library, keep a shared "warm" flag that stays on for ~300ms after a tooltip closes.)

## 9. Flicks and drags: hand off to a spring that keeps the release velocity

A fixed-duration transition after a flick throws away the user's speed and feels mechanical. On release, start a spring from the current velocity:

```js
animate(y, 0, { type: "spring", duration: 0.5, bounce: 0, velocity: y.getVelocity() });
// not: animate(y, 0, { duration: 0.3, ease: "easeInOut" })
```

Use the drag library's built-in inertia or snap where it has one (Motion `drag` + `dragTransition`, react-spring with `velocity`, GSAP InertiaPlugin).

## 10. Carousels and scrollers: rubber-band past the ends

Past the first or last item, don't stop dead and don't move 1:1. Add resistance that grows the further you pull, then spring back on release:

```js
// overscroll = px dragged past the end (positive), size = viewport width/height
const rubberBand = (overscroll, size, c = 0.55) => (1 - 1 / ((overscroll * c) / size + 1)) * size;
offset = rubberBand(over, width);           // while dragging past the edge
// on release: spring offset back to 0 (rule 9)
```

## Always

- **Respect reduced motion.** Under `@media (prefers-reduced-motion: reduce)`, replace movement (slides, shakes, scale, springs) with an instant change or a short opacity fade. Keep the information (the red error state, the step change), drop the motion.
- Keep UI transitions short: about **150–300ms** for feedback and small elements, up to ~350ms for larger moves. Exits a bit faster than entrances.
- Use `ease-out`-style curves (like `cubic-bezier(0.32, 0.72, 0, 1)`) for things appearing or responding to the user, and in-out curves (like `cubic-bezier(0.77, 0, 0.175, 1)`) for things moving across the screen. Avoid `linear` except for spinners and progress.
- Never block input while something animates, and make sure interrupting an animation midway (clicking again, reversing direction) goes smoothly from where it is.
