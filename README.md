# rene-stack

A collection of **passive skills** for AI coding agents. Each skill is a set of rules the agent applies **automatically**, without being asked, whenever the work matches. You never have to say "use the skill".

## Skills

| Skill | Kicks in when the agent… | What it enforces |
|---|---|---|
| [`console-logging`](skills/console-logging/SKILL.md) | writes or edits any `console.*` call in JS/TS | `console.log({ var })` labels, `console.table` for lists, `console.dir(…, { depth: null })` in Node, `console.group`/`groupEnd`, `time`/`trace`/`count`/`assert`, removes debug logs before finishing, never logs secrets |
| [`nested-border-radius`](skills/nested-border-radius/SKILL.md) | sets a border radius (CSS, Tailwind, styles, tokens) on something inside another rounded box | Concentric corners: `inner = R − border − padding`, never below half the container's radius, easing back to the element's own radius once the gap reaches `2R`. Applies the reverse to wrappers/focus rings |
| [`pill-buttons`](skills/pill-buttons/SKILL.md) | creates or styles a pill/rounded control with an icon and/or label | The icon pulled into the padding so it's concentric with the round end (`py − px`), the label getting back the space the curve steals (`r·(1 − π/4)·r / pill`), the real radius instead of `999px` in the math, and `:first-child`/`:last-child` edge rules so icon-left, icon-right, text-only and icon-only all work |
| [`ui-animation`](skills/ui-animation/SKILL.md) | adds or changes transitions, keyframes, animation-library calls, modals, accordions, steppers, toasts, theme toggles, tooltips, drags or carousels | Enter from scale 0.97 (never 0), press to 0.97, shake on errors, direction-aware step slides, `interpolate-size` for `height: auto`, transform instead of `top`/`left`, no transitions during theme switches, first-tooltip-only delay, velocity-keeping springs, rubber-band overscroll, and reduced-motion fallbacks |
| [`perceived-performance`](skills/perceived-performance/SKILL.md) | adds loading states, fetches data in a component, renders images/embeds, wires a button to a request, or writes like/save/delete actions and list refetches | Layout-matching skeletons instead of spinners (none for fast responses), reserved space via `width`/`height`/`aspect-ratio`, blur-up placeholders with fade-in (no lazy-loading the hero image), instant pending state on buttons, optimistic updates with rollback and an error message, and patching the changed item instead of reloading the page |
| [`prefetching`](skills/prefetching/SKILL.md) | adds or changes links, tabs, pagination, infinite scroll, search/filters, a fetch in a component, cache options, or a mutation that affects loaded data | Prefetching only the likely next step (hover/focus intent, next page, next wizard step) into the same cache the page reads, never GETs with side effects or whole lists, skipped on data saver/slow networks, stale requests cancelled with `AbortSignal` so old responses can't overwrite new ones, and cached data with a fresh time, invalidation after mutations and clearing on logout |
| [`no-ai-slop`](skills/no-ai-slop/SKILL.md) | builds or restyles a UI component, form/onboarding step, number display or input control (slider, picker, stepper, dial) | Strips the default tells (✨ badges, emoji headings, gradient text, filler copy, stock range inputs), one accent on one element, the answer as the biggest thing, controls shaped like the value with natural direction, whole-surface drag targets, hover cues, snapping with inertia that lands exactly, tabular digits where only the changed one rolls, tick sound/haptics, and a full slider a11y contract ([dial picker](skills/no-ai-slop/references/dial-picker.md)) |
| [`confirm-dialogs`](skills/confirm-dialogs/SKILL.md) | adds or changes a confirmation pop-up, delete/remove/discard prompt, destructive action or `window.confirm()` | Verb + noun titles instead of "Are you sure?", the exact object and consequence in the body, Cancel first and focused, buttons that say what happens (`Delete file`, not `YES`), text on one edge and buttons on the other, native `<dialog>` with `alertdialog` semantics, dark mode, and Undo instead of a dialog when the action is reversible |
| [`form-fields`](skills/form-fields/SKILL.md) | adds or changes a form, text input, password field, validation or submit button | Labels above the box that stay while typing, placeholders only as examples, rules shown up front and ticked off live instead of after a failure, errors that say how to fix it, buttons that say what happens (`Create account`, not `Submit`), no mystery disabled buttons, plus autocomplete, `aria-describedby`, contrast and dark mode |
| [`kpi-cards`](skills/kpi-cards/SKILL.md) | adds or changes a dashboard, KPI card, stat tile, scorecard, or a number with a delta, sparkline or progress bar | The question each metric answers picks its format (snapshot, change, sparkline, goal, threshold or mix) instead of one `▲ 2.4%` card for everything, deltas that name their baseline, colour for good/bad rather than up/down, pace markers on goals, zoomed threshold scales, honest missing data, and dark mode |
| [`api-error-handling`](skills/api-error-handling/SKILL.md) | creates or edits API routes, middleware, controllers or server setup | Typed `HttpError` subclasses, routes that *throw* instead of `res.status(500)`, one central error handler registered last, a 404 handler, Express 4 async caveat, no leaked internals on 5xx ([other frameworks](skills/api-error-handling/references/frameworks.md)) |

## Works with

`skills/*/SKILL.md` (the open [Agent Skills](https://agentskills.io) format) is the single source of truth. `scripts/build.mjs` generates each tool's native rule format into `dist/`.

| Tool | How it loads | Install |
|---|---|---|
| **Claude Code** | Native skill. Auto-loads by `paths` globs + description | `./install.sh` (global) or as a plugin, below |
| **OpenAI Codex CLI** | Native skill in `~/.codex/skills` | `./install.sh` (global) |
| **Gemini CLI** | `GEMINI.md` context | `./install.sh` (global) or `--project` |
| **Cursor** | `.cursor/rules/*.mdc`, auto-attached by globs | `./install.sh --project <dir> --cursor` |
| **GitHub Copilot** | `.github/instructions/*.instructions.md` with `applyTo` | `./install.sh --project <dir> --copilot` |
| **Windsurf** | `.windsurf/rules/*.md` with a glob trigger | `./install.sh --project <dir> --windsurf` |
| **Anything that reads `AGENTS.md`** (OpenCode, Aider, Zed, Jules, Amp…) | `AGENTS.md` | `./install.sh --project <dir> --agents` |

## Install

```bash
git clone https://github.com/rene-roid/rene-stack.git ~/rene-stack
cd ~/rene-stack

./install.sh                               # global: Claude Code + Codex (+ Gemini CLI if installed)
./install.sh --project ~/code/my-api       # one project, every tool (Cursor, Copilot, Windsurf, AGENTS.md, GEMINI.md)
./install.sh --project ~/code/my-api --cursor --agents   # only some tools
./install.sh --uninstall                   # remove global links
```

- Global installs are **symlinks**, so `git pull` updates every agent at once.
- `AGENTS.md`/`GEMINI.md` get a marked `<!-- rene-stack:start -->` block. Your own content in those files is kept, and reinstalling replaces only that block.
- An existing skill folder with the same name that isn't a rene-stack link is never overwritten.

**As a Claude Code plugin** (alternative to `install.sh`):

```
/plugin marketplace add rene-roid/rene-stack
/plugin install rene-stack@rene-stack
```

## Adding a skill

1. Create `skills/<name>/SKILL.md` with frontmatter:
   ```yaml
   ---
   name: <name>                # must match the folder
   description: What it covers. Apply automatically, without being asked, whenever <trigger>.
   paths: ["**/*.ts", "**/*.js"]   # optional file globs that auto-load it (no {a,b} braces)
   ---
   ```
   Put long material in `skills/<name>/references/*.md`. It's linked for Claude and Codex, and inlined for the other tools.
2. Run `node scripts/build.mjs` and commit `dist/` too. CI fails if `dist/` is stale.
3. Run `./install.sh` again to link the new skill.

The description is what makes a skill *passive*: say **when** it applies ("whenever you write X") rather than what it is, and always include "without being asked".
