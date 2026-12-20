# Backend reusable

This branch contains the reusable API and business logic extracted from CHHALA.

## Source of truth for the reference implementation

- Repository: https://github.com/aashifshah2007-jpg/Chhala-backend
- Reference branch: `refactor/client-setup-and-project-structure`
- Reference commit: `96027eee6166341345cb747d7c8a681a4d875dc7`

## Required preservation

Preserve all existing API contracts and behaviour before refactoring: public product reads, checkout and order creation, payment-proof handling, admin authentication and authorization, product CRUD, inventory adjustments, order management and status updates, review submission and moderation, sales analytics, storefront settings/content blocks, rate limiting, abuse protection, email notifications, health/readiness checks, CORS, validation, and security headers.

Do not change response shapes or endpoint paths without updating the frontend and tests together.

## Target organization

Use a small server bootstrap plus focused config, middleware, routes, controllers/services, data-access modules, and tests. Keep each module single-purpose and document its inputs, outputs, and security assumptions.

## Client configuration

All client-specific URLs, store identity, email credentials, Supabase URL, and service-role key must come from environment variables. Secrets must never be committed or exposed to the browser.

## Completion checks

- Existing endpoint contracts are covered by tests.
- No CHHALA-specific domain, brand name, or production URL is hardcoded.
- Health/readiness checks remain available.
- Auth, CORS, upload validation, and abuse-protection behaviour remain intact.
