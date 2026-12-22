---
name: form-fields
description: How to build form fields people can fill in without guessing (visible label above the input instead of placeholder-as-label, rules shown before typing and ticked off live, submit button that says what happens). Apply automatically, without being asked, whenever you add or change a form, text input, textarea, select, password field, sign-up/login/checkout/settings form, field validation or a submit button.
paths: ["**/*.css", "**/*.scss", "**/*.sass", "**/*.less", "**/*.tsx", "**/*.jsx", "**/*.ts", "**/*.js", "**/*.vue", "**/*.svelte", "**/*.astro", "**/*.html"]
---

# Form fields

The usual first draft puts "Full name", "Email" and "Password" inside the boxes as placeholders, reveals the password rules only after they've been broken, and ends with `Submit`. Each of those makes the user remember or guess something the form could have shown.

Apply all of these without announcing them.

## 1. The label goes above the box and stays there

A placeholder disappears with the first character, so the user can no longer see what the field is, check a filled-in form or make sense of an autofilled one.

- Every field has a visible `<label for>` above the input, on the same left edge, in full text colour.
- A placeholder is optional and only ever an **example** ("name@company.com"), never the label or a rule. Leave it out if it adds nothing, as with passwords.
- Keep the label closer to its own input (~6px) than to the field above it (~16px).
- `aria-label` alone isn't enough, because sighted users need the label too. The exception is a lone search box with a search icon and button.
- If most fields are required, mark the few that aren't: "Company (optional)".

## 2. Show the rules before they type, not after it fails

- Put any constraint right under the field from the start: password rules, allowed characters, date format, file size limit.
- For several rules, use a short checklist (`○ 8+ characters  ○ 1 number`) and tick each one live as it's met. Change the icon as well as the colour.
- An unmet rule stays neutral while typing. Don't turn it red mid-word.
- Validate a field when the user leaves it or submits, not on the first keystroke. Once it shows an error, re-check on every input so the error clears as soon as it's fixed.
- Errors go under the field and say how to fix it: "Enter an email like name@company.com", not "Invalid input". Keep what the user typed.
- The checklist must match the rules the server enforces.

## 3. The button says what happens

Use verb + noun, matching the form's title: `Create account`, `Save changes`, `Send message`, `Pay €24.00`. Never `Submit`, `OK` or a bare `Continue` on the last step.

Don't keep the button disabled until the form is valid, because nobody can tell why it's dead. Leave it enabled, and on submit show the errors and focus the first invalid field. Disable it only while the request is running ("Creating account…").

## 4. What every field needs

- The right `type`, `name`, `autocomplete` (`name`, `email`, `new-password`, `current-password`, `one-time-code`…) and, where useful, `inputmode`. Never block paste.
- Hints and errors linked with `aria-describedby`, plus `aria-invalid="true"` while in error.
- `font-size` of at least 16px on touch screens, since iOS Safari zooms into smaller inputs. Height of at least 44px.
- A clear focus state, and a border that's visible against the surface (3:1 contrast).
- Theme tokens for every colour, so light and dark both work. The primary button inverts in dark mode.

If the project has a `Field`/`Input`/`FormControl` component, use it, and build the label, hint and error into it once rather than at each usage.

## Reference implementation

```html
<form class="form" novalidate>
  <h2>Create your account</h2>

  <div class="field">
    <label for="name">Full name</label>
    <input id="name" name="name" autocomplete="name" required aria-describedby="name-error">
    <p class="error" id="name-error" data-message="Enter your name." hidden></p>
  </div>

  <div class="field">
    <label for="email">Email</label>
    <input id="email" name="email" type="email" autocomplete="email" placeholder="name@company.com" required aria-describedby="email-error">
    <p class="error" id="email-error" data-message="Enter an email like name@company.com." hidden></p>
  </div>

  <div class="field">
    <label for="password">Password</label>
    <input id="password" name="password" type="password" autocomplete="new-password" required
           pattern="(?=.*[0-9]).{8,}" aria-describedby="password-rules password-error">
    <ul class="rules" id="password-rules">
      <li data-rule=".{8,}">8+ characters<span class="sr-only"></span></li>
      <li data-rule="[0-9]">1 number<span class="sr-only"></span></li>
    </ul>
    <p class="error" id="password-error" data-message="Use 8 or more characters, including a number." hidden></p>
  </div>

  <button type="submit">Create account</button>
</form>
```

```css
.form {
  --surface: #fff; --text: #18181b; --muted: #66666e; --line: #8c8c95; --ok: #1a7f45; --danger: #c9281b;
  display: grid; gap: 1rem; max-width: 24rem; padding: 1.5rem;
  border-radius: 1.25rem; background: var(--surface); color: var(--text);
}
@media (prefers-color-scheme: dark) { /* or the project's dark selector */
  .form { --surface: #1c1c1f; --text: #fafafa; --muted: #a1a1aa; --line: #71717a; --ok: #4ade80; --danger: #ff8a7a; }
}
.form h2 { margin: 0; font-size: 1.25rem; }
.field { display: grid; gap: 0.375rem; }
.field label { font-size: 0.875rem; font-weight: 500; }
.field input {
  box-sizing: border-box; width: 100%; min-height: 2.75rem; padding: 0 0.875rem;
  border: 1px solid var(--line); border-radius: 0.75rem;
  background: transparent; color: inherit; font: inherit; font-size: 1rem;
}
.field input::placeholder { color: var(--muted); opacity: 1; }
.field input:focus-visible { outline: 2px solid var(--text); outline-offset: -1px; }
.field input[aria-invalid="true"] { border-color: var(--danger); }
.field .error { margin: 0; color: var(--danger); font-size: 0.8125rem; }
.rules { display: flex; flex-wrap: wrap; gap: 0.25rem 1rem; margin: 0; padding: 0; list-style: none; color: var(--muted); font-size: 0.8125rem; }
.rules li::before { content: "○" / ""; display: inline-block; width: 1.25em; }
.rules li.met { color: var(--ok); }
.rules li.met::before { content: "✓" / ""; }
.form button {
  min-height: 2.75rem; border: 0; border-radius: 0.75rem;
  background: var(--text); color: var(--surface); font: inherit; font-weight: 500; cursor: pointer;
}
.form button:focus-visible { outline: 2px solid var(--text); outline-offset: 2px; }
.sr-only { position: absolute; width: 1px; height: 1px; overflow: hidden; clip-path: inset(50%); white-space: nowrap; }
```

```js
const form = document.querySelector(".form");
const inputs = [...form.querySelectorAll(".field input")];

function validate(input) {
  const error = document.getElementById(`${input.id}-error`);
  const ok = input.checkValidity();
  input.setAttribute("aria-invalid", String(!ok));
  error.textContent = ok ? "" : error.dataset.message;
  error.hidden = ok;
  return ok;
}

for (const input of inputs) {
  input.addEventListener("blur", () => { if (input.value) validate(input); });
  input.addEventListener("input", () => {
    if (input.getAttribute("aria-invalid") === "true") validate(input);
    for (const rule of input.closest(".field").querySelectorAll("[data-rule]")) {
      const met = new RegExp(rule.dataset.rule).test(input.value);
      rule.classList.toggle("met", met);
      rule.querySelector(".sr-only").textContent = met ? " (met)" : "";
    }
  });
}

form.addEventListener("submit", (event) => {
  event.preventDefault();
  const invalid = inputs.filter((input) => !validate(input));
  if (invalid.length) return invalid[0].focus();
  createAccount(new FormData(form));
});
```

Server errors (such as "That email already has an account. Log in instead?") go in the same place under the field they belong to. For the error shake and other motion, follow the **ui-animation** skill.
