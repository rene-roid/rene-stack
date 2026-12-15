---
name: nested-border-radius
description: How to pick border-radius for a rounded element nested inside another rounded element (button in a card, image in a card, input in a field group, active tab pill in a track, inner panel in a modal, chip in a container). Apply automatically, without being asked, whenever you write or change CSS, Tailwind classes, inline styles or design tokens that set a border radius on something sitting inside another rounded box.
paths: ["**/*.css", "**/*.scss", "**/*.sass", "**/*.less", "**/*.tsx", "**/*.jsx", "**/*.vue", "**/*.svelte", "**/*.astro", "**/*.html", "**/*.mdx"]
---

# Nested border radius

When a rounded element sits inside a rounded container, giving both **the same radius** looks off. With a 12px card, 12px button and 4px gap, the gap is 4px along the sides but about 6px at the corner. Fix it in three steps, and apply them without announcing them.

## The variables

| Name | Meaning |
|---|---|
| `R` | Container's (card's) `border-radius` |
| `d` | **Total distance between the two edges** = container `border-width` + container `padding` (+ any gap/margin between them) |
| `own` | The radius the inner element has when it stands alone (its design-system radius). For pill shapes, cap it at half the element's height. |

## Step 1: Share the center (concentric radius)

Every rounded corner is part of a circle, and the two circles should share a center. Then the gap is even all the way around:

```
inner = R - d          // 12px card, 4px padding → 8px button
```

## Step 2: Count the border

The container's radius is measured at its **outer** edge, so everything between the two edges counts, **including the border**:

```
inner = R - border - padding        // 12 - 1 - 4 = 7, not 8
```

Forgetting a 1px border is the most common reason "correct" nesting still looks slightly off.

## Step 3: The exception, for large gaps

Pure subtraction only works for **small** gaps. As `d` grows, `R - d` shrinks to 4, 2, then 0. That far apart, the two corners stop reading as a pair, and a square button in a round card looks broken. So:

1. Stay concentric (`R - d`) while that result is **at least half the card's radius** (`R / 2`).
2. **Never go below `R / 2`.**
3. As the edges move further apart, **ease back to the inner element's own radius**. It's fully back once `d ≥ 2R`.

```ts
/** Radius for an element nested inside a rounded container. All values in px. */
export function nestedRadius({ outer: R, border = 0, padding, own = R }: {
  outer: number; border?: number; padding: number; own?: number;
}): number {
  const d = border + padding;
  const concentric = R - d;                              // steps 1 + 2
  const floor = Math.min(R / 2, own);                    // step 3: never below half the card's radius
  const easeBack = Math.min(own, (own * Math.max(0, d - R / 2)) / (1.5 * R)); // reaches `own` at d = 2R
  return Math.round(Math.max(concentric, floor, easeBack));
}
```

Values for a 12px card (`own` = 12), which you can use to sanity-check:

| d (border + padding) | 0 | 2 | 4 | 5 | 6 | 9 | 12 | 15 | 18 | 21 | ≥ 24 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| inner radius | 12 | 10 | 8 | 7 | 6 | 6 | 6 | 6 | 8 | 10 | 12 |

## Writing it in code

**Plain CSS**: compute in custom properties. Keep them **unitless** and multiply by `1px` at the end, because CSS can't divide a length by a length in every browser:

```css
.card {
  --card-r: 12; --card-border: 1; --card-pad: 4;
  border: calc(var(--card-border) * 1px) solid var(--line);
  border-radius: calc(var(--card-r) * 1px);
  padding: calc(var(--card-pad) * 1px);
}
.card > .button {
  --own: 12;
  --d: calc(var(--card-border) + var(--card-pad));
  border-radius: calc(1px * max(
    var(--card-r) - var(--d),
    min(var(--card-r) / 2, var(--own)),
    min(var(--own), var(--own) * max(0, var(--d) - var(--card-r) / 2) / (1.5 * var(--card-r)))
  ));
}
```

If the numbers are fixed, just write the resulting value (`border-radius: 7px`) with a short comment showing the math (`/* 12 - 1 - 4 */`). Don't ship the formula where a constant will do.

**Tailwind**: work out the number, then use the scale step that matches (v4: `rounded-sm` 4, `rounded-md` 6, `rounded-lg` 8, `rounded-xl` 12, `rounded-2xl` 16, `rounded-3xl` 24; check the project's config) or an arbitrary value like `rounded-[7px]`. Example: `rounded-xl p-1` card → `rounded-lg` button; add `border` (1px) → `rounded-[7px]`.

**Design tokens / components**: if a container component owns its radius and padding, derive the child radius from the same tokens (a CSS variable or a helper like `nestedRadius`) instead of hard-coding it, so changing the card's padding keeps the corners right. If the platform has a concentric API, use it (e.g. SwiftUI's `ConcentricRectangle` / container shapes).

## Rules that always apply

- **Never give a nested element the same radius as its container** unless `d ≥ 2R` (step 3 says it's back to its own radius by then).
- Every time you change a container's radius, border or padding, **recompute the children's radius too**.
- Apply it at **every** level: a card in a modal in a sheet each gets its radius from the one directly around it.
- **The reverse applies too**: a wrapper drawn *around* an element (a custom focus ring, a highlight frame, a halo div) needs `outer = inner + d`. Native `outline` with `outline-offset` and `box-shadow` spread already follow this, so prefer them over hand-made ring elements.
- Only corners that actually sit inside a rounded corner need it. An element touching a straight edge, or with a large margin from the corner, keeps its own radius.
