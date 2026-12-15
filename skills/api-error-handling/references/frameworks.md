# Same pattern, other frameworks

The principle doesn't change: **routes throw typed errors, and one central place maps them to responses.** Only the hook differs. If the framework ships its own HTTP error type, use that instead of a custom `HttpError`.

## Fastify

Async handlers that throw are handled natively, so no wrapper is needed. Register the handlers on the **root instance before** registering route plugins, so every route inherits them.

```ts
app.setErrorHandler((err, req, reply) => {
  if (err instanceof HttpError) {
    return reply.status(err.statusCode).send({ error: { message: err.message, details: err.details } });
  }
  if (err.validation) { // Fastify's built-in schema validation
    return reply.status(400).send({ error: { message: "Invalid request", details: err.validation } });
  }
  req.log.error(err);
  return reply.status(500).send({ error: { message: "Internal Server Error" } });
});
app.setNotFoundHandler((req, reply) => reply.status(404).send({ error: { message: "Not Found" } }));
```

## Hono

Use Hono's own `HTTPException` (`import { HTTPException } from "hono/http-exception"`), e.g. `throw new HTTPException(404, { message: "User not found" })`.

```ts
app.onError((err, c) => {
  if (err instanceof HTTPException) return c.json({ error: { message: err.message } }, err.status);
  console.error(err);
  return c.json({ error: { message: "Internal Server Error" } }, 500);
});
app.notFound((c) => c.json({ error: { message: "Not Found" } }, 404));
```

## Koa

The error-catching middleware goes **first**, because it wraps everything after it. `ctx.throw(400, "msg")` creates an `http-errors` error with `status` and `expose`.

```ts
app.use(async (ctx, next) => {
  try {
    await next();
  } catch (err: any) {
    const status = err instanceof HttpError ? err.statusCode : err.expose ? err.status : 500;
    if (status >= 500) ctx.app.emit("error", err, ctx); // log
    ctx.status = status;
    ctx.body = { error: { message: status >= 500 ? "Internal Server Error" : err.message } };
  }
});
```

## NestJS

Don't build your own classes. Use the built-ins: `throw new NotFoundException("User not found")`, plus `BadRequestException`, `UnauthorizedException`, `ForbiddenException` and `ConflictException`. For a custom response shape or logging, write **one** global exception filter (`@Catch()` class implementing `ExceptionFilter`, registered with `app.useGlobalFilters(...)`) instead of try/catch in controllers.

## Next.js App Router (`app/**/route.ts`)

There's no global error middleware for route handlers, so wrap each handler once:

```ts
type Handler = (req: Request, ctx: any) => Promise<Response>;

export const withErrorHandling = (handler: Handler): Handler => async (req, ctx) => {
  try {
    return await handler(req, ctx);
  } catch (err) {
    if (err instanceof HttpError) {
      return Response.json({ error: { message: err.message, details: err.details } }, { status: err.statusCode });
    }
    console.error(err);
    return Response.json({ error: { message: "Internal Server Error" } }, { status: 500 });
  }
};

export const GET = withErrorHandling(async (req) => { /* throw new NotFoundError(...) */ });
```

Server Actions are different: return a typed result (`{ ok: false, error }`) for expected failures instead of throwing, because thrown errors are hidden from the client in production.
