---
name: pill-buttons
description: How to lay out the inside of pill-shaped and rounded controls (buttons, chips, tags, badges, segmented items, toggles) that hold an icon and/or a text label, so the icon is centred in the round end and the text keeps its real padding. Apply automatically, without being asked, whenever you create or style a fully rounded or rounded control, write `rounded-full`/`border-radius: 999px` on something with content, or place an icon next to text inside a rounded control.
paths: ["**/*.css", "**/*.scss", "**/*.sass", "**/*.less", "**/*.tsx", "**/*.jsx", "**/*.vue", "**/*.svelte", "**/*.astro", "**/*.html", "**/*.mdx"]
---

# Pill buttons

The usual pill is `padding: 0.5em 1em; border-radius: 999px`, and it's wrong in two ways:

1. **The icon is off-centre in its round end.** It's 1em from the side but only 0.5em from the top and bottom, so it doesn't sit concentric with the curve.
2. **The curve eats the text's space.** The round end cuts away the corners next to the label, so the text *looks* closer to the edge than its padding: about **12px of optical space, not 16**.

Fix both with math instead of eyeballing. The math holds for any padding, any radius, either icon side, icon-only and text-only.

## The CSS

```css
.pill {
  --py: 0.5em;                          /* vertical padding */
  --px: 1em;                            /* horizontal padding */
  --bw: 0px;                            /* border width (set 1px for outlined pills) */
  --pill: calc(var(--py) + 0.5lh + var(--bw)); /* the REAL full-pill radius: half the height */
  --r: min(var(--radius, 999px), var(--pill)); /* clamp, so 999px still works in the math */

  display: inline-flex;
  align-items: center;
  border-width: var(--bw);
  padding: var(--py) var(--px);
  gap: max(var(--py), var(--px) - (1lh - 1cap) / 2);
  border-radius: var(--r);
}

/* Each part names the room it needs at the edge... */
.pill > .icon {
  width: 1lh;
  height: 1lh;
  --edge: calc(var(--py) - var(--px));  /* negative: pull the icon into the padding → concentric */
}
.pill > .label {
  --edge: calc(var(--r) * (1 - pi / 4) * var(--r) / var(--pill)); /* give back what the curve stole */
}

/* ...and two rules hand it to whichever part is at each end. */
.pill > :first-child { margin-inline-start: var(--edge); }
.pill > :last-child  { margin-inline-end: var(--edge); }
```

Set the radius by overriding `--radius` (e.g. `--radius: 6px` for a rounded rectangle). Leave it unset for a full pill.

## Why each line is there

- **`--pill = py + 0.5lh + bw`**: the control's height is `2·py + 1lh + 2·bw` (one line of text, vertical padding and the border), so half of it is the true radius of a full pill. `border-radius` is measured at the outer border edge, so leaving out a border makes the ends flat. Always declare the border through `--bw`. Note that `<button>` has a 2px border by default.
- **Never feed `999px` into the math.** The formulas need the radius the browser actually draws. With `999px`, the label edge becomes ~10,000px. That's why `--r` is clamped with `min(…, var(--pill))`.
- **Icon: `py − px`.** A `1lh` icon with a negative start margin of `py − px` ends up `py` from the edge on all three sides, centred in the round end ("8 all around" for 0.5em/1em at 16px).
- **Label: `r · (1 − π/4) · r / pill`.** A rounded corner of radius `r` removes `r²(1 − π/4)` of area from its square. Two corners (top and bottom) spread over the height `2·pill` cost an average width of `r²(1 − π/4) / pill`. Add exactly that back at the label's outer end and its optical space matches the padding again: a full 16px pill gets about +4px. For a small radius, like 5px, it's almost nothing, which is correct.
- **`gap: max(py, px − (1lh − 1cap)/2)`**: the icon is a `1lh` box, but text only *looks* `1cap` tall. Shrink the icon-to-text gap by the empty half-line so the gap reads like the padding, but never below `py`.
- **`:first-child` / `:last-child`**: `margin-inline-start/end` only know "start" and "end". Each part declares its own `--edge`, and the position rules apply it. So icon-left, icon-right, text-only and icon-only all work with no extra classes. An icon-only pill gets `py − px` on both sides and becomes a perfect circle. Logical properties also make it right-to-left safe.

## Gotchas

- **Wrap the text in an element** (`<span class="label">`). `:first-child`/`:last-child` ignore bare text nodes, so in `<button><svg/>Approve</button>` the icon is both first and last child and gets pulled in on both sides.
- **Keep the parts at the pill's font-size and line-height.** Unregistered custom properties inherit as *tokens*, so `0.5em` and `lh` in `--py`/`--pill` are resolved on the child that uses them. If a child changes font-size, register the variables on the pill instead: `@property --py { syntax: "<length>"; inherits: true; initial-value: 0px; }` (same for `--px`, `--pill`, `--r`).
- **Browser support**: `lh`, `cap` and `pi` are in all current evergreen browsers (Chrome/Edge 118+, Safari 17.2+, Firefox 120+). If the project must support older ones, compute the same numbers in px with the same formulas.
- **Fixed-height controls** (`height: 32px` instead of padding-driven): use `--pill: calc(32px / 2)` and derive `--py` from the height.
- **Tailwind**: don't approximate this with `px-4 py-2 rounded-full`. Put the CSS above in a component class (`@layer components { .pill { … } }`) or the project's button component, and keep `rounded-full` for decorative shapes without content.
- If the project has a button component, put this inside it once rather than repeating it at each usage.
- Pills nested in a rounded container still follow the **nested-border-radius** skill for their own outer corner.
