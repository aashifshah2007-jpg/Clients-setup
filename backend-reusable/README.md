# Backend reusable

This branch is the target for the reusable API and business logic extracted from CHHALA.

## Current status

The branch currently contains the extraction specification in [CHHALA_BASELINE_AND_EXTRACTION.md](CHHALA_BASELINE_AND_EXTRACTION.md), but it is **not yet a runnable extracted backend**. Do not deploy this branch as an application.

## Current source of truth

- Repository: https://github.com/aashifshah2007-jpg/Chhala-backend
- Branch: `main`
- Audited commit: `49b0ac048edd57a33f2b652bd3ae99d08f73cca6`

The older reference branch/commit previously listed here is not the current baseline.

## Preserve

Public catalogue/storefront reads, order creation, trusted price verification, payment-proof handling, COD/bank workflow, idempotency, atomic inventory reservation, durable checkout/review abuse protection, admin token verification + allowlist, dashboard/sales, product/media CRUD, inventory history, order/payment status, review moderation, email, CORS, security headers, health/readiness and validation.

## Client configuration

All client URLs, allowed frontend origins, Supabase URL/service-role key, email credentials, bucket names and optional integrations must come from server environment variables. Secrets must never be committed or exposed to the browser.

## Completion gates

See the extraction document for module boundaries, known risks and security/test gates. Port the implementation incrementally while preserving the existing frontend API contract. The actual modules and tests still need to be extracted before this branch can be called reusable.
