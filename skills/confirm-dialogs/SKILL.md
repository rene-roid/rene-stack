---
name: confirm-dialogs
description: How to design confirmation pop-ups that say what will happen instead of "Are you sure?" (verb + noun title, named object and consequence, Cancel first, action label on the button, one edge for text and one for buttons). Apply automatically, without being asked, whenever you add or change a confirmation dialog, alert dialog, delete/remove/discard/leave prompt, destructive action, or a window.confirm() call.
paths: ["**/*.css", "**/*.scss", "**/*.sass", "**/*.less", "**/*.tsx", "**/*.jsx", "**/*.ts", "**/*.js", "**/*.vue", "**/*.svelte", "**/*.astro", "**/*.html"]
---

# Confirm dialogs

Don't ship the "Are you sure?" pop-up: centred text, "This action cannot be undone. Please confirm to continue.", and `YES` / `NO`. It never says what is about to happen, so people click through it. Someone who reads **only the buttons** should still know what they're agreeing to.

| | Before | After |
|---|---|---|
| Title | Are you sure? | **Delete file?** |
| Body | This action cannot be undone. Please confirm to continue. | This will permanently delete **"Project brief.pdf"**. This can't be undone. |
| Buttons | `YES` `NO` | `Cancel` `Delete file` |
| Layout | Everything centred | Text on the left edge, buttons on the right edge |

Apply all of these without announcing them.

## 1. Title: verb + noun

Name the action and the thing: "Delete file?", "Remove member?", "Discard draft?", "Cancel subscription?". Never "Are you sure?", "Warning" or "Confirm".

## 2. Body: name the exact object and the real consequence

- Put the actual name in the sentence and make it stand out (full text colour, medium weight) from the muted text around it: This will remove **Sarah** from your workspace.
- Say "This can't be undone" only when it's true. If it can be recovered, say how: "You can restore it from Trash for 30 days."
- Mention side effects the user can't see: "Its 12 shared links will stop working."
- Drop filler such as "Please confirm to continue".
- For several items, use the count in every place: "Delete 3 files?" and `Delete 3 files`.

## 3. Buttons: safe one first, and the action says what happens

- Order is `Cancel`, then the action at the far right edge.
- The action repeats the title's verb and noun: `Delete file`, `Remove member`. Never `Yes`, `OK` or `Confirm`.
- The safe button is `Cancel`. When the action is itself a cancellation, `Cancel` is ambiguous, so use `Keep subscription` / `Cancel subscription`.
- Sentence case, not `ALL CAPS`.
- Only the action is filled. Use red if it's destructive and the normal primary colour if it isn't. Cancel is outlined.

## 4. Layout: one edge each

Centred text starts every line at a different place, so the eye has too many places to start. Left-align the title and body on one edge, and align the button group to the opposite edge. Add a small round `×` in the top corner, which does the same as Cancel.

## 5. Behaviour

- Use the project's dialog component (Radix/shadcn `AlertDialog` etc.) if it has one. Otherwise use native `<dialog>` with `showModal()`, which provides the focus trap, `Esc`, the backdrop and focus return. Never `window.confirm()`.
- `role="alertdialog"`, with `aria-labelledby` pointing to the title and `aria-describedby` to the body.
- Initial focus goes on **Cancel** for destructive actions, so a stray Enter is harmless.
- `Esc` and `×` always mean cancel.
- If the action is a request, keep the dialog open with the action button disabled and showing progress ("Deleting…"). Close on success. On failure, show the error inside the dialog and let the user retry.
- Style it with theme tokens so it works in light and dark. In dark mode the surface is lighter than the page.

## First ask whether it needs a dialog

Confirming everything trains people to click through. If the action is easy to reverse, do it immediately and offer **Undo** in a toast. Keep the dialog for actions that are destructive, expensive or affect other people. For catastrophic ones (deleting a whole workspace), also require typing the name.

## Reference implementation

```html
<dialog class="confirm" id="delete-file" role="alertdialog" aria-labelledby="df-title" aria-describedby="df-body">
  <form method="dialog">
    <h2 id="df-title">Delete file?</h2>
    <p id="df-body">This will permanently delete <strong>“Project brief.pdf”</strong>. This can’t be undone.</p>
    <div class="actions">
      <button value="cancel" autofocus>Cancel</button>
      <button value="confirm" class="danger">Delete file</button>
    </div>
    <button value="cancel" class="close" aria-label="Close">
      <svg viewBox="0 0 16 16" width="12" height="12" aria-hidden="true"><path d="M3 3l10 10M13 3L3 13" stroke="currentColor" stroke-width="2" stroke-linecap="round"/></svg>
    </button>
  </form>
</dialog>
```

```css
.confirm {
  --surface: #fff; --text: #18181b; --muted: #66666e; --line: #d9d9de; --chip: #f0f0f3; --danger: #d92d20;
  box-sizing: border-box;
  width: min(26rem, calc(100vw - 2rem));
  margin: auto;                      /* CSS resets often remove this, which un-centres the dialog */
  padding: 1.5rem;
  border: 0;
  border-radius: 1.25rem;
  background: var(--surface);
  color: var(--text);
  box-shadow: 0 16px 40px rgb(0 0 0 / 0.16);
  text-align: start;
}
@media (prefers-color-scheme: dark) { /* or the project's dark selector */
  .confirm { --surface: #1c1c1f; --text: #fafafa; --muted: #a1a1aa; --line: #3f3f46; --chip: #2c2c30; }
}
.confirm::backdrop { background: rgb(0 0 0 / 0.4); }
.confirm h2 { margin: 0; padding-inline-end: 2.5rem; font-size: 1.25rem; line-height: 1.3; }
.confirm p  { margin: 0.5rem 0 0; color: var(--muted); line-height: 1.45; overflow-wrap: anywhere; }
.confirm strong { color: var(--text); font-weight: 500; }
.confirm .actions { display: flex; flex-wrap: wrap; justify-content: flex-end; gap: 0.5rem; margin-top: 1.5rem; }
.confirm button { font: inherit; color: inherit; cursor: pointer; }
.confirm .actions button {
  min-height: 2.5rem; padding: 0 1.125rem;
  border: 1px solid var(--line); border-radius: 0.75rem;
  background: transparent; font-weight: 500;
}
.confirm .actions .danger { border-color: transparent; background: var(--danger); color: #fff; }
.confirm .close {
  position: absolute; top: 1.25rem; inset-inline-end: 1.25rem;
  display: grid; place-items: center; width: 2rem; height: 2rem; padding: 0;
  border: 0; border-radius: 50%; background: var(--chip); color: var(--muted);
}
.confirm button:focus-visible { outline: 2px solid currentColor; outline-offset: 2px; }
.confirm .danger:focus-visible { outline-color: var(--danger); }
```

```js
const dialog = document.querySelector("#delete-file");
function confirmDelete() {
  dialog.returnValue = "";           // Esc keeps the previous value, so clear it on every open
  dialog.showModal();
  return new Promise((resolve) =>
    dialog.addEventListener("close", () => resolve(dialog.returnValue === "confirm"), { once: true }));
}
if (await confirmDelete()) await deleteFile();
```

This version closes as soon as the user chooses. For a request that can fail, make the action `type="button"` and call `dialog.close("confirm")` only after it succeeds. Insert user-provided names with `textContent` or the framework's escaping, never as raw HTML. For the entrance and press animations, follow the **ui-animation** skill.
