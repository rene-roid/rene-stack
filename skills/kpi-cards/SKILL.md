---
name: kpi-cards
description: How to design KPI cards and stat tiles that answer a question instead of only showing a number (snapshot, change, trend, goal, threshold or mix, each with its own format). Apply automatically, without being asked, whenever you add or change a dashboard, KPI card, stat tile, metric, scorecard, analytics overview, or a number shown with a percentage change, sparkline or progress bar.
paths: ["**/*.css", "**/*.scss", "**/*.sass", "**/*.less", "**/*.tsx", "**/*.jsx", "**/*.ts", "**/*.js", "**/*.vue", "**/*.svelte", "**/*.astro", "**/*.html"]
---

# KPI cards

The usual first draft is a grid of identical cards: label, big number, grey `▲ 2.4%` pill. Every number can be accurate and every card still wrong, because each metric answers a different question and they've all been given the same format. A KPI card shouldn't just show a number. It should answer a question.

Apply all of these without announcing them.

## 1. Write the question first, then pick the format

For each metric, decide the one question the reader has about it. The question picks the format:

| Question | Format | Example |
|---|---|---|
| How many do we have? | **Snapshot**: a larger number and its "as of" time, no delta | Total accounts **48,210**, as of today |
| Is it improving? | **Change**: number, coloured delta and what it's compared with | Signups **1,204**, ↑ 12% vs last week |
| What's the trend? | **Sparkline**: number and a line over a stated period, with the last point marked | Sessions **84.2K**, last 30 days |
| Are we on track? | **Goal**: progress bar, target and time left | Sales this quarter **$38K**, 76% of $50K · 12 days left |
| Are we meeting the standard? | **Threshold**: bar with a marker at the limit, and a status in words | Uptime **99.2%**, SLA requires 99.9%, `Below SLA` |
| What's the mix? | **Segmented bar**: total and labelled parts | Support tickets **312**, Open 40% · Pending 25% · Done 35% |

- One question per card. Don't stack a delta, a sparkline and a progress bar on the same number.
- If nobody can say what question a metric answers, leave the metric out.
- If several cards really do ask the same question, they share a format. The aim is fit, not variety.
- Print the question as a small line at the bottom of the card when the audience doesn't know the metrics well. Leave it out when the label already makes it obvious.

## 2. Give every number its context

- **A delta always names its baseline**: "↑ 12% vs last week". A bare `▲ 2.4%` can't be interpreted.
- **Compare equal periods.** Compare a week in progress with the same days of last week, not with the full week.
- **Colour means good or bad, not up or down.** Rising churn is red and falling response time is green. Store which direction is good with each metric. Use a neutral colour when neither is.
- Changes in a percentage are in points: 98.0% → 99.2% is "+1.2 pts", not "+1.2%".
- With no baseline (new metric, previous value 0), write "No data for last week", not `∞%`, `NaN%` or `0%`.

## 3. Draw the bars and lines honestly

- **Goal**: percentage alone doesn't say whether it's on track. Mark where it should be by now (`elapsed / total` of the period) and say "Behind pace" or "On pace". 76% is bad news when 87% of the quarter is gone. Past 100%, cap the bar and keep the real number in the text.
- **Threshold**: on a 0–100 scale, 99.2% and 99.9% look the same. Zoom in to the range that matters (such as 98–100%) and print that range, since the bar no longer starts at zero.
- **Sparkline**: no axes or gridlines, but always state the period. Fit the scale to the data. Break the line where data is missing instead of drawing zero.
- **Mix**: 2 to 4 parts, with the rest grouped as "Other". Label them directly, give them a fixed order, and make sure the rounded percentages add up to 100.
- Never rely on colour alone. Arrows, status words and labels must carry the meaning too.

## 4. Card styling

- Same card size, padding and label position across the grid. Only the inside changes.
- The value is the largest thing. The snapshot's is larger still, because the number is the whole answer.
- `font-variant-numeric: tabular-nums` on numbers that update live. Format with `Intl.NumberFormat` (`notation: "compact"` for 84.2K), and put the exact value in a tooltip or the detail view when it's shortened.
- One accent for neutral data (lines, goal bars). Keep red and green for judgement.
- Put the metric people act on first. Around 4 to 6 cards is enough for an overview.
- Loading: a skeleton with the card's shape. Failed: "Couldn't load" with a retry, never `0`. An actual zero is shown as `0`.

If the project has a card, chart or stat component, extend it with a variant per question instead of adding a parallel one.

## Reference implementation

The bars and the line are `aria-hidden` because the text beside them already says everything they show.

```html
<section class="kpis" aria-label="Key metrics">
  <article class="kpi snapshot">
    <h3>Total accounts</h3>
    <p class="value">48,210</p>
    <p class="note">As of today</p>
    <p class="question">How many do we have?</p>
  </article>

  <article class="kpi">
    <h3>Signups</h3>
    <p class="value">1,204</p>
    <p class="note"><strong class="good">↑ 12%</strong> vs last week</p>
    <p class="question">Is it improving?</p>
  </article>

  <article class="kpi">
    <h3>Sessions</h3>
    <p class="value">84.2K</p>
    <svg class="spark" data-values="61,58,63,70,67,65,72,76,71,74,80,77,83,86,84.2" aria-hidden="true"></svg>
    <p class="note">Last 30 days, up from 61K</p>
    <p class="question">What’s the 30-day trend?</p>
  </article>

  <article class="kpi">
    <h3>Sales this quarter</h3>
    <p class="value">$38K</p>
    <div class="bar" style="--fill: 76%; --mark: 87%" aria-hidden="true"></div>
    <p class="note"><strong>76%</strong> of $50K · 12 days left <span class="status warn">Behind pace</span></p>
    <p class="question">Are we on track?</p>
  </article>

  <article class="kpi">
    <h3>Uptime</h3>
    <p class="value">99.2%</p>
    <!-- scale is 98–100%: (99.2 - 98) / 2 = 60%, (99.9 - 98) / 2 = 95% -->
    <div class="bar bad" style="--fill: 60%; --mark: 95%" aria-hidden="true"></div>
    <p class="note">SLA requires 99.9% · bar shows 98–100% <span class="status bad">Below SLA</span></p>
    <p class="question">Are we meeting the standard?</p>
  </article>

  <article class="kpi">
    <h3>Support tickets</h3>
    <p class="value">312</p>
    <div class="mix" aria-hidden="true"><i style="flex-grow: 40"></i><i style="flex-grow: 25"></i><i style="flex-grow: 35"></i></div>
    <ul class="note legend"><li>Open 40%</li><li>Pending 25%</li><li>Done 35%</li></ul>
    <p class="question">What’s the mix?</p>
  </article>
</section>
```

```css
.kpis {
  --surface: #fff; --text: #18181b; --muted: #66666e; --line: #e4e4e8; --track: #e4e4e8;
  --accent: #2456e6; --idle: #a1a1aa; --good: #1a7f45; --bad: #c9281b; --warn: #8f5400;
  display: grid; gap: 0.75rem;
  grid-template-columns: repeat(auto-fit, minmax(min(100%, 16rem), 1fr));
}
@media (prefers-color-scheme: dark) { /* or the project's dark selector */
  .kpis {
    --surface: #1c1c1f; --text: #fafafa; --muted: #a1a1aa; --line: #303035; --track: #3a3a40;
    --accent: #7c9dff; --idle: #71717a; --good: #4ade80; --bad: #ff8a7a; --warn: #fbbf24;
  }
}
.kpi {
  display: flex; flex-direction: column; gap: 0.5rem; padding: 1.25rem;
  border: 1px solid var(--line); border-radius: 1rem; background: var(--surface); color: var(--text);
}
.kpi :is(h3, p, ul) { margin: 0; padding: 0; }
.kpi h3 { color: var(--muted); font-size: 0.875rem; font-weight: 500; }
.kpi .value { font-size: 1.75rem; font-weight: 600; line-height: 1.1; letter-spacing: -0.02em; font-variant-numeric: tabular-nums; }
.kpi.snapshot .value { font-size: 2.5rem; }
.kpi .note { color: var(--muted); font-size: 0.8125rem; line-height: 1.5; }
.kpi .note strong { color: var(--text); font-weight: 600; }
.kpi .note .good { color: var(--good); }
.kpi .note .bad { color: var(--bad); }
.kpi .question { margin-top: auto; padding-top: 0.5rem; font-size: 0.8125rem; font-weight: 500; }

.kpi .bar { --tone: var(--accent); position: relative; height: 0.375rem; margin-block: 0.375rem; border-radius: 1rem; background: var(--track); }
.kpi .bar.bad { --tone: var(--bad); }
.kpi .bar::before { content: ""; position: absolute; inset: 0 auto 0 0; width: min(var(--fill), 100%); border-radius: inherit; background: var(--tone); }
.kpi .bar::after { content: ""; position: absolute; inset-block: -0.25rem; left: var(--mark); width: 2px; background: var(--text); }

.kpi .status { display: inline-block; padding: 0 0.5rem; border-radius: 1rem; font-weight: 600; white-space: nowrap; background: color-mix(in srgb, currentColor 12%, transparent); }
.kpi .status.warn { color: var(--warn); }

.kpi .mix { display: flex; gap: 2px; height: 0.375rem; margin-block: 0.375rem; }
.kpi .mix i { flex-basis: 0; border-radius: 1rem; background: var(--part); }
.kpi :is(.mix, .legend) > :nth-child(1) { --part: var(--accent); }
.kpi :is(.mix, .legend) > :nth-child(2) { --part: var(--idle); }
.kpi :is(.mix, .legend) > :nth-child(3) { --part: var(--good); }
.kpi .legend { display: flex; flex-wrap: wrap; gap: 0 0.875rem; list-style: none; }
.kpi .legend li::before { content: ""; display: inline-block; width: 0.5rem; height: 0.5rem; margin-inline-end: 0.375rem; border-radius: 50%; background: var(--part); }

.kpi .spark { width: 100%; height: 2.5rem; overflow: visible; color: var(--accent); }
.kpi .spark path { fill: none; stroke: currentColor; stroke-linecap: round; stroke-linejoin: round; vector-effect: non-scaling-stroke; }
```

```js
// Stretches to the card's width. The end dot is a zero-length round-capped stroke, so it stays circular.
function sparkline(svg, values) {
  const min = Math.min(...values), range = Math.max(...values) - min;
  const points = values.map((v, i) => [
    values.length > 1 ? (i / (values.length - 1)) * 100 : 100,
    range ? 28 - ((v - min) / range) * 26 : 15,          // flat data sits in the middle
  ]);
  const path = (d, width) => {
    const el = document.createElementNS("http://www.w3.org/2000/svg", "path");
    el.setAttribute("d", d);
    el.setAttribute("stroke-width", width);
    return el;
  };
  svg.setAttribute("viewBox", "0 0 100 30");
  svg.setAttribute("preserveAspectRatio", "none");
  svg.replaceChildren(path(`M${points.join("L")}`, 2), path(`M${points.at(-1)}h0`, 7));
}
for (const svg of document.querySelectorAll(".spark")) sparkline(svg, svg.dataset.values.split(",").map(Number));

// upIsGood: true, false, or null when neither direction is good
function delta(current, previous, upIsGood) {
  if (!previous) return null;                             // caller shows "No data for last week"
  const change = (current - previous) / Math.abs(previous);
  const percent = Math.round(Math.abs(change) * 100);
  if (percent === 0) return { text: "No change", tone: "" };
  const up = change > 0;
  return { text: `${up ? "↑" : "↓"} ${percent}%`, tone: upIsGood === null ? "" : up === upIsGood ? "good" : "bad" };
}
```

For loading states, follow the **perceived-performance** skill.
