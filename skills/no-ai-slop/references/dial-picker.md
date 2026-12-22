# Dial picker

A ruler-style value picker that applies every no-ai-slop rule: drag anywhere, inertia that lands on a whole value, rolling tabular digits that move only when they change, one accent on the needle, hover glow, tick sound and haptics, full keyboard and screen-reader support, and reduced motion. It's vanilla, so port it as-is into the project's framework (keep the logic in an effect or action, and the markup in the component).

## Markup

```html
<div class="dial-card">
  <p class="dial-question" id="age-q">How old are you?</p>
  <div class="dial" role="slider" tabindex="0" aria-labelledby="age-q"
       aria-valuemin="13" aria-valuemax="100" aria-valuenow="30" aria-valuetext="30 years old">
    <div class="dial-readout" aria-hidden="true">
      <span class="dial-value"></span>
      <span class="dial-unit">years old</span>
    </div>
    <div class="dial-track" aria-hidden="true">
      <div class="dial-ticks"></div>
      <div class="dial-needle"></div>
    </div>
  </div>
</div>
```

## CSS

```css
.dial-card {
  --accent: oklch(0.72 0.17 50);           /* the ONE accent: only the needle uses it */
  --muted: color-mix(in oklch, currentColor 55%, transparent);
  --step: 12px;                             /* distance between ticks */
  display: grid; gap: 0.5rem; justify-items: center;
}
.dial-question { margin: 0; font-size: 0.9375rem; color: var(--muted); }

.dial { width: 100%; outline: none; cursor: grab; touch-action: pan-y; user-select: none; }
.dial.dragging { cursor: grabbing; }

.dial-readout { display: grid; justify-items: center; margin-bottom: 1rem; }
.dial-value {
  display: flex;
  font-size: clamp(3rem, 12vw, 5rem); font-weight: 600; line-height: 1; letter-spacing: -0.02em;
  font-variant-numeric: tabular-nums;
}
.dial-unit { font-size: 0.75rem; color: var(--muted); }

/* One slot per digit. Old and new glyphs stack in the same grid cell while they swap. */
.dial-slot { display: inline-grid; overflow: clip; }
.dial-slot > span { grid-area: 1 / 1; animation: 180ms cubic-bezier(0.32, 0.72, 0, 1) both; }
.dial-slot > .in-up    { animation-name: dial-in-up; }
.dial-slot > .out-up   { animation-name: dial-out-up; }
.dial-slot > .in-down  { animation-name: dial-in-down; }
.dial-slot > .out-down { animation-name: dial-out-down; }
@keyframes dial-in-up    { from { translate: 0 60%;  filter: blur(0.04em); opacity: 0; } }
@keyframes dial-out-up   { to   { translate: 0 -60%; filter: blur(0.04em); opacity: 0; } }
@keyframes dial-in-down  { from { translate: 0 -60%; filter: blur(0.04em); opacity: 0; } }
@keyframes dial-out-down { to   { translate: 0 60%;  filter: blur(0.04em); opacity: 0; } }

.dial-track {
  position: relative; height: 56px; overflow: clip; border-radius: 12px;
  mask-image: linear-gradient(90deg, transparent, #000 20%, #000 80%, transparent);
  transition: box-shadow 200ms ease-out;
}
.dial:focus-visible .dial-track { outline: 2px solid color-mix(in oklch, currentColor 70%, transparent); outline-offset: 2px; }
.dial:hover .dial-track, .dial:focus-visible .dial-track {
  box-shadow: inset 0 0 0 1px color-mix(in oklch, currentColor 18%, transparent),
              0 0 24px -6px color-mix(in oklch, currentColor 25%, transparent);
}
.dial-ticks {
  position: absolute; inset-block: 0; left: calc(50% - var(--step) / 2);
  display: flex; will-change: translate;
}
.dial-ticks > i {
  flex: none; width: var(--step); position: relative;
  background: linear-gradient(var(--muted), var(--muted)) center 14px / 1px 12px no-repeat;
}
.dial-ticks > i.major { background-size: 1.5px 20px; background-position: center 10px; }
.dial-ticks > i.major::after {
  content: attr(data-label); position: absolute; bottom: 4px; left: 50%; translate: -50% 0;
  font-size: 0.625rem; color: var(--muted); font-variant-numeric: tabular-nums;
}
.dial-needle {
  position: absolute; left: 50%; top: 6px; width: 2px; height: 30px; translate: -50% 0;
  border-radius: 1px; background: var(--accent);
}

@media (prefers-reduced-motion: reduce) {
  .dial-slot > span { animation: none !important; }
  .dial-slot > [class^="out-"] { display: none; }
}
```

## JS

```js
export function createDial(el, { min, max, value, unit = "", sound = true, onChange } = {}) {
  const TAU = 325;                                     // inertia decay, ms
  const ticks = el.querySelector(".dial-ticks");
  const out = el.querySelector(".dial-value");
  const step = () => parseFloat(getComputedStyle(ticks.parentElement).getPropertyValue("--step")) || 12;
  const reduced = matchMedia("(prefers-reduced-motion: reduce)");
  const clamp = (x) => Math.min(max, Math.max(min, x));

  let pos = clamp(value), shown = null, raf = 0, audio = null, lastTick = 0;

  for (let i = min; i <= max; i++) {
    const t = document.createElement("i");
    if (i % 10 === 0) { t.className = "major"; t.dataset.label = i; }
    ticks.append(t);
  }

  function setDigits(n, up) {
    const s = String(n);
    while (out.children.length < s.length) out.prepend(slot());
    while (out.children.length > s.length) out.firstElementChild.remove();
    [...out.children].forEach((sl, i) => {
      if (sl.dataset.d === s[i]) return;               // only the delta moves
      sl.dataset.d = s[i];
      sl.querySelectorAll('[class^="out-"]').forEach((o) => o.remove()); // fast runs: drop stale exits
      const old = sl.lastElementChild;
      if (old && shown !== null) {
        old.className = up ? "out-up" : "out-down";
        old.addEventListener("animationend", () => old.remove(), { once: true });
      } else old?.remove();
      const next = document.createElement("span");
      next.textContent = s[i];
      if (shown !== null) next.className = up ? "in-up" : "in-down";
      sl.append(next);
    });
  }
  function slot() { const sl = document.createElement("span"); sl.className = "dial-slot"; return sl; }

  function feedback(now) {
    if (now - lastTick < 16) return;                   // at most one tick per frame
    lastTick = now;
    navigator.vibrate?.(4);
    if (!sound || !audio) return;
    const o = audio.createOscillator(), g = audio.createGain(), t = audio.currentTime;
    o.frequency.value = 1800;
    g.gain.setValueAtTime(0.03, t);
    g.gain.exponentialRampToValueAtTime(0.0001, t + 0.03);
    o.connect(g).connect(audio.destination);
    o.start(t); o.stop(t + 0.03);
  }

  function render() {
    ticks.style.translate = `${-(pos - min) * step()}px 0`;
    const v = clamp(Math.round(pos));
    if (v === shown) return;
    const up = shown === null || v > shown;
    setDigits(v, up);
    if (shown !== null) { feedback(performance.now()); onChange?.(v); }
    shown = v;
    el.setAttribute("aria-valuenow", v);
    el.setAttribute("aria-valuetext", unit ? `${v} ${unit}` : String(v));
  }

  function goTo(target) {
    target = clamp(Math.round(target));
    cancelAnimationFrame(raf);
    if (reduced.matches) { pos = target; render(); return; }
    const amp = target - pos, t0 = performance.now();
    raf = requestAnimationFrame(function frame(now) {
      const left = amp * Math.exp(-(now - t0) / TAU);
      pos = Math.abs(left) < 0.005 ? target : target - left;
      render();
      if (pos !== target) raf = requestAnimationFrame(frame);
    });
  }

  const wakeAudio = () => { if (sound && !audio) audio = new AudioContext(); };

  // Drag anywhere on the control. Finger moves left → ruler moves left → value goes up.
  let anchor = null, samples = [];
  el.addEventListener("pointerdown", (e) => {
    if (e.button !== 0) return;
    wakeAudio();
    cancelAnimationFrame(raf);
    el.setPointerCapture(e.pointerId);
    el.classList.add("dragging");
    anchor = { x: e.clientX, pos };
    samples = [{ t: e.timeStamp, pos }];
  });
  el.addEventListener("pointermove", (e) => {
    if (!anchor || !el.hasPointerCapture(e.pointerId)) return;
    pos = clamp(anchor.pos - (e.clientX - anchor.x) / step());
    render();
    samples.push({ t: e.timeStamp, pos });
    while (samples.length > 2 && e.timeStamp - samples[0].t > 100) samples.shift(); // last ~100ms only
  });
  const end = (e) => {
    if (!anchor) return;
    anchor = null;
    if (el.hasPointerCapture(e.pointerId)) el.releasePointerCapture(e.pointerId);
    el.classList.remove("dragging");
    const a = samples[0], b = samples.at(-1), dt = b.t - a.t;
    const held = e.timeStamp - b.t > 80;                // finger stopped before lifting: no throw
    const velocity = dt > 0 && !held ? (b.pos - a.pos) / dt : 0; // value-units per ms
    goTo(pos + velocity * TAU);
  };
  el.addEventListener("pointerup", end);
  el.addEventListener("pointercancel", end);

  let wheelTimer;
  el.addEventListener("wheel", (e) => {
    e.preventDefault();
    cancelAnimationFrame(raf);
    pos = clamp(pos + (Math.abs(e.deltaX) > Math.abs(e.deltaY) ? e.deltaX : -e.deltaY) / step());
    render();
    clearTimeout(wheelTimer);
    wheelTimer = setTimeout(() => goTo(pos), 120);    // snap once the wheel stops
  }, { passive: false });

  el.addEventListener("keydown", (e) => {
    const base = shown ?? Math.round(pos);
    const to = { ArrowRight: base + 1, ArrowUp: base + 1, ArrowLeft: base - 1, ArrowDown: base - 1,
                 PageUp: base + 10, PageDown: base - 10, Home: min, End: max }[e.key];
    if (to === undefined) return;
    e.preventDefault();
    wakeAudio();
    goTo(to);
  });

  render();
  return { get value() { return shown; }, set value(v) { goTo(v); } };
}
```

Use: `createDial(document.querySelector(".dial"), { min: 13, max: 100, value: 30, unit: "years old" })`.

## Notes when porting

- **React**: keep `pos` in a ref, not state. A re-render per animation frame would stutter. Only call `onChange`/`setState` with the whole value.
- **Scroll direction**: the wheel maps "scroll up" to a higher value (natural mapping: more is up), and horizontal trackpad swipes follow the ruler.
- **Different ranges**: change the `i % 10` major-tick interval to fit (5 for 0–50, 100 for 0–2000), and `--step` for density. Below ~8px the ticks blur together on low-DPI screens.
- **Sound**: wire `sound` to the app's settings. It's on by default here only because the dial is a direct-manipulation control.
