---
name: api-error-handling
description: How to handle errors in HTTP APIs and backend route handlers (Express by default, plus Fastify, Hono, Koa, NestJS and Next.js route handlers). Apply automatically, without being asked, whenever you create or edit an API route, endpoint, controller, middleware or server setup, write a try/catch in a request handler, decide which status code a failure returns, or add error classes.
paths: ["**/routes/**", "**/route.ts", "**/route.js", "**/api/**", "**/controllers/**", "**/handlers/**", "**/middleware/**", "**/middlewares/**", "**/errors/**", "**/server.js", "**/server.ts", "**/server.mjs", "**/app.js", "**/app.ts", "**/app.mjs", "**/main.ts"]
---

# API error handling

The goal is **level 3**: routes throw *descriptive, typed errors*, and **one central handler** turns them into the right HTTP response.

| Level | Pattern | Verdict |
|---|---|---|
| 1 | `try { … } catch { res.status(500).json(…) }` in every route | ❌ Repetitive, and everything is a 500 |
| 2 | One error middleware, routes just throw | 🟡 Clean, but still everything is a 500 |
| 3 | Custom `HttpError` subclasses + central middleware that maps them | ✅ Do this |

Apply this without announcing it. If the user's existing code is level 1 or 2 and you're touching it anyway, move the part you touch toward level 3 and say so in one line.

## Step 0: Look before you write

1. **Reuse what exists.** Search for an existing `HttpError`/`AppError`/`ApiError` class, error middleware or response helper. If there is one, extend it and keep its response shape. Never add a second, parallel system.
2. **Find the framework and its version** in `package.json`. For anything other than Express, read [references/frameworks.md](references/frameworks.md).
3. **Express 4 vs 5 matters.** Express **5** forwards errors thrown or rejected inside `async` handlers to the error middleware. Express **4 does not**: an `async` route that throws leaves the request hanging. On Express 4, wrap async handlers (see `asyncHandler` below) or add `import "express-async-errors"` once at the top of the entry file, whichever the project already uses.

## Step 1: Error classes (`errors/HttpError.ts`)

```ts
export class HttpError extends Error {
  constructor(
    public readonly statusCode: number,
    message: string,
    public readonly details?: unknown,
  ) {
    super(message);
    this.name = new.target.name; // "BadRequestError", not "Error"
    // Only needed if tsconfig "target" is ES5: Object.setPrototypeOf(this, new.target.prototype);
  }
}

export class BadRequestError extends HttpError {
  constructor(message = "Bad Request", details?: unknown) { super(400, message, details); }
}
export class UnauthorizedError extends HttpError {
  constructor(message = "Unauthorized") { super(401, message); }
}
export class ForbiddenError extends HttpError {
  constructor(message = "Forbidden") { super(403, message); }
}
export class NotFoundError extends HttpError {
  constructor(message = "Not Found") { super(404, message); }
}
export class ConflictError extends HttpError {
  constructor(message = "Conflict", details?: unknown) { super(409, message, details); }
}
```

Only add the subclasses the code actually uses. Pick the status by meaning: 400 malformed or invalid input, 401 not authenticated, 403 authenticated but not allowed, 404 resource missing, 409 state conflict (duplicate, version mismatch), 422 only if the project already uses it for validation.

## Step 2: Routes throw, they don't respond with errors

```ts
app.get("/users/:id", async (req, res) => {
  const user = await db.user.findUnique({ where: { id: req.params.id } });
  if (!user) throw new NotFoundError(`User ${req.params.id} not found`);
  res.json(user);
});
```

- **Never** write `res.status(500).json(...)` or `res.status(4xx)` for error cases inside a route. Throw the matching error instead.
- Use `try/catch` in a route **only** to:
  - **translate** a low-level error into a typed one, e.g. a Prisma `P2002` unique violation → `throw new ConflictError("Email already registered")`;
  - **recover** with a real fallback;
  - **clean up** in `finally`.
- **Never** catch, log and carry on as if nothing happened (swallowing). If you can't handle it, let it propagate.
- In plain callbacks (not `async`) on Express 4, pass the error to `next(err)` instead of throwing.

## Step 3: One central handler (`middleware/errorHandler.ts`)

```ts
import type { ErrorRequestHandler, RequestHandler } from "express";
import { HttpError, NotFoundError } from "../errors/HttpError";

export const notFound: RequestHandler = (req, _res, next) => {
  next(new NotFoundError(`Route ${req.method} ${req.originalUrl} not found`));
};

// Express recognises error middleware ONLY by its 4 parameters. Keep `next` even if unused.
export const errorHandler: ErrorRequestHandler = (err, req, res, next) => {
  if (res.headersSent) return next(err); // response already streaming: let Express close it

  if (err instanceof HttpError) {
    res.status(err.statusCode).json({ error: { message: err.message, details: err.details } });
    return;
  }

  // Errors from body-parser / http-errors that are safe to show (e.g. malformed JSON → 400)
  const status = (err as { status?: unknown }).status;
  if (typeof status === "number" && status >= 400 && status < 500 && (err as { expose?: unknown }).expose === true) {
    res.status(status).json({ error: { message: (err as Error).message } });
    return;
  }

  // Unexpected: log everything server-side, reveal nothing to the client.
  console.error({ err, method: req.method, url: req.originalUrl }); // or the project's logger
  res.status(500).json({ error: { message: "Internal Server Error" } });
};
```

If the project validates with **zod** (or similar), map its error in the same handler: `if (err instanceof ZodError)` → 400 with `details: err.issues`. Better still, throw `new BadRequestError("Invalid body", err.issues)` from the validation middleware.

## Step 4: Register in the right order (`server.ts`)

```ts
app.use(express.json());
app.use("/users", usersRouter);   // …all routes and other middleware first
app.use(notFound);                // then the 404 for unmatched routes
app.use(errorHandler);            // error handler LAST, just before listen
app.listen(PORT, () => console.log(`Listening on port ${PORT}`));
```

Express runs middleware in registration order. An error handler registered before the routes never sees their errors.

## Express 4 only: `asyncHandler`

```ts
import type { RequestHandler } from "express";
export const asyncHandler = (fn: RequestHandler): RequestHandler =>
  (req, res, next) => { Promise.resolve(fn(req, res, next)).catch(next); };

router.get("/:id", asyncHandler(async (req, res) => { /* may throw */ }));
```

## Rules that always apply

- **One response shape** for every error, e.g. `{ error: { message, details? } }`. Keep the project's shape if it already has one.
- **Never leak internals on 5xx**: no stack traces, SQL, file paths or upstream error text in the response body. Log them instead.
- **Log 5xx with context** (method, URL, request id, the error with stack). Don't log expected 4xx at error level. They're the client's fault, so use `warn`/`debug` if at all.
- **Never put secrets in error messages or logs** (tokens, passwords, connection strings).
- Leave crashes outside requests to the process: on `unhandledRejection`/`uncaughtException`, log and exit so the supervisor restarts the process. Don't keep running in an unknown state.
- **Verify**: after wiring it up, hit an unknown route (expect 404), send malformed JSON (expect 400) and trigger an unexpected throw (expect a generic 500 plus a server log).
