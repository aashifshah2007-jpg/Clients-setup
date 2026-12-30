# Backend reusable: CHHALA baseline and extraction contract

Status: **architecture and extraction specification; not yet a runnable extracted backend**.

## Audited source

- Repository: https://github.com/aashifshah2007-jpg/Chhala-backend
- Branch: main
- Audited commit: 49b0ac048edd57a33f2b652bd3ae99d08f73cca6
- Current application is a large Express `server.js` with product and email service modules.

The older source branch/SHAs referenced by the original README are not the current main-branch baseline.

## Behaviour and API contracts to preserve

- Public health/readiness and product/storefront reads.
- Order creation with server-side product/price verification, customer/order validation and payment-proof handling.
- COD and bank-transfer/manual proof workflow; do not advertise eSewa/Khalti as integrated until a verified provider callback exists.
- Persistent checkout abuse protection using the `consume_order_rate_limit` RPC; HMAC-hashed IP keys; review submission throttling.
- Idempotent order creation using `client_ref` and unique index.
- Atomic stock reservation through `create_order_with_stock`; aggregate duplicate product lines before reservation.
- Admin token verification with Supabase Auth `getUser(accessToken)`, then an explicit `public.admins` allowlist check.
- Admin dashboard/sales analytics, order list, signed payment-proof access, payment-status update, order-status update.
- Product create/edit, media paths, archive/restore/permanent delete, inventory adjustment/history.
- Review submission with private contact data, moderation and email notifications.
- CORS allowlist, security headers, JSON body limits, request validation and rate limiting.

## Extraction boundaries

- `src/app.js`: Express construction, middleware registration and route mounting only.
- `src/config/env.js`: required env validation and typed limits.
- `src/config/cors.js`: exact origin allowlist; no wildcard.
- `src/middleware/require-admin.js`: bearer parsing, Supabase token verification, admin allowlist.
- `src/middleware/rate-limit.js`: in-memory low-risk endpoint limiter plus durable database-backed abuse protection.
- `src/routes/public.routes.js`, `orders.routes.js`, `reviews.routes.js`, `admin.routes.js`, `health.routes.js`.
- `src/services/orders.js`, `products.js`, `inventory.js`, `reviews.js`, `payments.js`, `email.js`, `analytics.js`.
- `src/db/supabase.js`: server-only service-role client.
- `src/validators/`: order, product, review, status and media-path schemas.
- `tests/`: route contract, authorization, abuse limits, inventory concurrency, idempotency and upload tests.

Keep endpoint paths, status codes and response JSON compatible with the current frontend until both are migrated in one tested change.

## Security and correctness requirements

- Keep `SUPABASE_SERVICE_ROLE_KEY` exclusively in server environment variables. Never log bearer tokens, payment-proof contents or customer secrets.
- Verify the Supabase access token with Auth; never decode a JWT and trust its claims without verification.
- Check the admin allowlist on every protected request. Fail closed if the allowlist lookup fails.
- Validate product IDs, quantities, variant selections, payment method, customer fields, proof-file MIME/size and storage paths on the server.
- Recalculate prices from the database. Ignore browser-supplied prices and totals.
- Keep stock reservation and order insertion transactional; preserve idempotency for retries.
- Use parameterized Supabase query APIs/RPCs. Keep privileged RPC execute grants restricted to service_role.
- Use exact CORS origins and do not treat CORS as authorization.
- Use a shared/durable limiter for endpoints exposed across multiple instances. The current simple in-memory limiter is per-process and is not sufficient as the only protection for horizontally scaled services.
- Add request correlation IDs and redact PII from logs.
- Configure trusted proxy behaviour explicitly for the deployment topology; do not blindly trust arbitrary forwarded IP headers.
- Keep health liveness separate from readiness checks that depend on Supabase.

## Known follow-up risks from the current source

- The main `server.js` is still a monolith; extraction must be behaviour-preserving and incremental.
- In-memory `rateLimit()` state is process-local; keep durable RPC limits for checkout/reviews and decide which admin/public endpoints need shared limits.
- Review all order status transitions for inventory semantics. In particular, define whether moving an order to `Returned` should release/restock inventory, and implement that atomically only after agreeing on business rules.
- Add explicit tests for duplicate client references under concurrent requests and stock reservation rollback.
- Verify upload cleanup if an order fails after a proof object has been uploaded.
- Do not expose raw provider/database error details in public responses.

## Client configuration

Use environment variables for Supabase URL/service-role key, frontend origins, email provider credentials, sender identity, request limits and optional integrations. Each client gets an isolated Supabase project and independent secrets. No CHHALA URL, client name, product data or bucket name should be hardcoded in reusable modules.

## Completion gates

- Existing frontend contract tests pass against the extracted backend.
- Integration tests cover unauthenticated, expired-token, non-admin and admin requests.
- Concurrency tests prove stock cannot go negative and duplicate submissions do not create duplicate orders.
- No service-role key or client secret appears in repository files or responses.
- A new client can deploy with its own env config and empty database without editing business logic.

This document does not claim that the backend has been ported; the reusable branch still needs the actual modules and tests.
