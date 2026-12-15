---
name: console-logging
description: How to write debug output in JavaScript/TypeScript. Apply automatically, without being asked, whenever you add, change or suggest a console.* call, debug a JS/TS value, or inspect objects, arrays, timings or call flow in the browser or Node.
paths: ["**/*.js", "**/*.jsx", "**/*.mjs", "**/*.cjs", "**/*.ts", "**/*.tsx", "**/*.mts", "**/*.cts", "**/*.vue", "**/*.svelte", "**/*.astro"]
---

# Console logging

Apply these rules every time you write a `console.*` call. Don't announce them. Just write the log correctly.

## 1. Label every value with object shorthand

Never log a bare value. It's unreadable among other output.

```js
console.log(userName);              // ❌ prints: John
console.log("userName:", userName); // ❌ works, but extra typing and drifts on rename
console.log({ userName });          // ✅ prints: { userName: "John" }
console.log({ userName, userEmail, age }); // ✅ several at once, each labelled
```

`{ userName }` is shorthand for `{ userName: userName }`, so the variable name becomes the label and stays correct when you rename it.
For an expression, give it a name: `console.log({ total: items.length })`.

## 2. Pick the right method for the shape of the data

| Data | Use | Why |
|---|---|---|
| Array of objects, or object of objects | `console.table(rows)` / `console.table(rows, ["name", "age"])` | Prints a scannable table, and the 2nd arg picks columns |
| Deeply nested object in **Node** | `console.dir(obj, { depth: null })` | `console.log` cuts off past depth 2 (`[Object]`) |
| Object you need as a **snapshot**, or text to copy | `console.log(JSON.stringify(obj, null, 2))` | Indented and frozen at log time |
| Object in the **browser** that mutates later | `console.log(structuredClone(obj))` | DevTools shows a live reference evaluated on expand, so a clone shows the value *at that moment* |

`JSON.stringify` caveats: it drops functions and `undefined`, turns `Map` and `Set` into `{}`, turns `Date` into a string, and **throws on circular references**. For those, prefer `console.dir` or `structuredClone`.

## 3. Group related logs

Don't scatter logs through a flow. Gather them and wrap them:

```js
console.group("checkout");          // or console.groupCollapsed(...) to start closed
console.log({ cart });
console.table(cart.items);
console.log({ total });
console.groupEnd();                 // ✅ correct
```

The closing call is **`console.groupEnd()`**. `console.unGroup()` and `console.endGroup()` **do not exist** and throw `TypeError`. Every `group()` needs its matching `groupEnd()` on every path, including early returns, or later output stays indented.

## 4. Use the specialised helpers instead of hand-rolling

| Need | Use |
|---|---|
| How long something takes | `console.time("fetchUsers")` … `console.timeEnd("fetchUsers")` (same label) |
| Who called this | `console.trace("reached here")` |
| How many times this runs | `console.count("render")` |
| Log only when something is wrong | `console.assert(cond, "message", { ctx })`, which prints only when `cond` is falsy |
| Severity | `console.warn` / `console.error` for problems, so DevTools filtering and stderr routing work |

## 5. Debug logs are temporary

- Logs you add to investigate a bug are scaffolding. **Remove them before you say the task is done**, unless the user asked to keep them. Mention any you deliberately left in.
- If the project has a real logger (`pino`, `winston`, `consola`, `debug`, a `logger` module), use it in committed code instead of `console.*`. Use its levels (`debug`/`info`/`warn`/`error`) and pass structured fields: `logger.info({ userId }, "user created")`.
- Respect an existing `no-console` lint rule. Don't disable it to get a log through.
- **Never log secrets or personal data**: passwords, tokens, API keys, cookies, full `Authorization` headers, card numbers. Redact first: `console.log({ user: { ...user, password: "[redacted]" } })`.
