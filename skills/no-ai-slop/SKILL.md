---
name: no-ai-slop
description: How to take a UI component past the generic first draft that AI tools produce, so it looks designed and feels physical instead of templated (hierarchy, one accent, controls shaped like the value, whole-surface hit targets, snapping and inertia, rolling tabular digits, hover cues, tick feedback). Apply automatically, without being asked, whenever you build or restyle a UI component, form or onboarding step, card, number display, or an input control such as a slider, picker, stepper, dial, rating or range.
paths: ["**/*.css", "**/*.scss", "**/*.sass", "**/*.less", "**/*.tsx", "**/*.jsx", "**/*.ts", "**/*.js", "**/*.vue", "**/*.svelte", "**/*.astro", "**/*.html", "**/*.mdx"]
---

# No AI slop

The first draft an AI tool makes for "ask the user their age" looks like this: a white card, a `✨ Step 3 of 7` badge, a `🎂` and a purple-gradient "How old are you?", the subtitle "This helps us personalize your experience!", a stock `<input type="range">` and a gradient `Continue →` pill. Nothing is wrong with it, and nothing was *decided*. Slop is what you get when every choice is left at the default.

Non-slop isn't extra decoration. Each detail answers a question about the person using the control: what are they looking at, what do they touch, how do they know it moved? Apply the rules below whenever their situation comes up, without announcing them.

## 1. Remove the default tells first

Delete these unless the product's own design system asks for them:

- Sparkle/emoji badges (`✨ New`, `✨ Step 3 of 7`) and emoji in headings.
- Purple→indigo (or any) gradients on text, and gradient buttons by default.
- Filler microcopy that explains nothing ("This helps us personalize your experience!", "Let's get started! 🚀"). Exclamation marks in UI copy. If a subtitle isn't specific, cut it.
- Everything in the accent colour: heading, badge, slider, button, focus ring.
- Every element centred with the same weight and size.
- A stock widget (`<input type="range">`, `<select>`, a number field) for a value that has an obvious physical shape (rule 4).

Use the project's existing tokens, fonts and components. If there are none, start neutral (near-black on off-white or the reverse, one sans-serif) and add colour only through rule 2.

## 2. One accent, in one place (Von Restorff effect)

The thing that's different is the thing that gets remembered. Give the accent colour to the **single element that carries the state**, such as the needle on a dial, the selected segment or the primary action. Keep the rest neutral. If two things use the accent, neither stands out.

## 3. The answer is the biggest thing on screen (visual hierarchy)

Size by importance, not by DOM order. In an input step the value being chosen is the hero. The question is a quiet label and the unit is small, right under the value:

```css
.question { font-size: 0.9375rem; color: var(--muted); }
.value    { font-size: clamp(3rem, 12vw, 5rem); font-weight: 600; line-height: 1; letter-spacing: -0.02em; }
.unit     { font-size: 0.75rem; color: var(--muted); }
```

Squint at the screen: the first thing you see should be what the user is deciding.

## 4. Make the control look and move like the thing it controls

Pick the control from the value, not from the component library (skeuomorphism plus natural mapping):

| Value | Control |
|---|---|
| Age, weight, height, temperature, price range | A horizontal ruler/dial with ticks under a fixed needle |
| Time, date parts | Vertical wheels |
| Volume, zoom, intensity | A continuous slider whose fill is the level |
| A few named options | A segmented control, not a dropdown |

Map the direction the way the world does: **more is right or up, less is left or down**. That holds for the drag, the arrow keys, the wheel and the digit animation (rule 8). When it looks like a real dial and moves like one, nobody needs instructions, so you don't add a hint label.

## 5. The whole surface is the target (Fitts's law)

Bigger targets are faster to hit. Don't make people grab a 16px thumb: the entire width of the control drags, and a tap anywhere on it works. Keep it at least 44px tall. Use pointer capture so the drag doesn't break when the finger leaves the element, and `touch-action: pan-y` so a horizontal control still lets the page scroll vertically on touch screens.

## 6. Show it's interactive before it's touched (visual cues)

A custom control has to announce itself: a soft glow or border on `:hover` and `:focus-visible`, and `cursor: grab` switching to `grabbing` while dragging. Fade the ticks toward the edges (`mask-image`) so the dial reads as continuing beyond its frame.

## 7. Snap to valid values, and keep the throw's momentum (snapping + inertia)

Values are whole years, not 37.4. A flick should glide and slow down, then land **exactly** on a valid value, without stopping and then hopping into place. Project where the throw will end, round that, then decay toward it:

```js
const TAU = 325;                                  // ms, the iOS-like decay time constant
function release(velocity) {                      // velocity in value-units per ms
  goTo(Math.round(pos + velocity * TAU));
}
function goTo(target) {
  target = clamp(target);
  const amp = target - pos, t0 = performance.now();
  cancelAnimationFrame(raf);
  raf = requestAnimationFrame(function step(now) {
    const left = amp * Math.exp(-(now - t0) / TAU);
    pos = Math.abs(left) < 0.005 ? target : target - left;
    render();
    if (pos !== target) raf = requestAnimationFrame(step);
  });
}
```

Measure the velocity from the last ~100ms of pointer samples, not from the last event alone. Keyboard and wheel input go through the same `goTo`, so everything moves the same way. For other draggables, the **ui-animation** skill's spring hand-off rule applies.

## 8. Numbers: tabular figures, only the changed digit moves, in the direction of change

- **`font-variant-numeric: tabular-nums`** on every number that changes. Every digit gets the same width, so `19 → 20` doesn't nudge the layout.
- **Animate only the delta.** Render one slot per digit and only animate the slots whose digit changed. `39 → 40` rolls both, while `41 → 42` rolls just the ones place.
- **Object constancy.** The old digit slides out and the new one slides in. The digits don't swap or crossfade, so the eye can follow the change. Going up, the new digit comes from below and the old one leaves upward. Going down, it's mirrored.
- **Motion blur.** Add a short blur that clears as the digit settles (`filter: blur(0.04em) → blur(0)` over ~180ms). It smooths fast runs of numbers. Keep it subtle, since it's a cue and not an effect.

## 9. Feedback for each step (multimodal)

Each whole-value change gets a detent: a very short, quiet tick sound (Web Audio, ~30ms, low gain) and, where supported, `navigator.vibrate(4)`. Rules:

- Only for direct-manipulation controls (dials, wheels, drags). Never on page load, hover or ordinary clicks.
- At most one tick per animation frame, even when a flick skips several values.
- Create the `AudioContext` inside the first `pointerdown`/`keydown` (browsers require a user gesture), and give the app a way to turn sound off.

## 10. A custom control must stay accessible

Replacing a native input means rebuilding what it gave you for free:

- `role="slider"`, `tabindex="0"`, `aria-valuemin`/`aria-valuemax`/`aria-valuenow`, and `aria-valuetext="42 years old"` updated on every change. Give it a label (`aria-labelledby` pointing to the question).
- Keys: `←`/`↓` −1, `→`/`↑` +1, `PageDown`/`PageUp` ±10, `Home`/`End` to min/max.
- Hide the animated digit slots from assistive tech (`aria-hidden`) because `aria-valuetext` carries the value.
- `prefers-reduced-motion: reduce`: no inertia glide, no rolling or blur. Jump straight to the value. Keep the sound and haptics optional and the snapping.

## Don't stop at the first version

Before calling UI work done, go through it once as the user: what do I look at first, what do I touch, how do I know it worked, what happens if I flick it? Every answer should come from a deliberate choice above, not a default.

A complete dial/ruler picker that applies all ten rules (vanilla JS and CSS, easy to port to React/Vue/Svelte) is in [the dial picker reference](references/dial-picker.md). Use it as the starting point whenever a ruler, dial or picker is needed.
