# Reusable client storefront setup

This repository is the shared foundation for repeatable client storefront projects. Each client must have an isolated Supabase project, independent secrets, branding, products, media and orders.

## Reusable implementation branches

- `frontend-reusable`: storefront and admin UI extraction. Current status and feature contract: [frontend-reusable/CHHALA_BASELINE_AND_EXTRACTION.md](frontend-reusable/CHHALA_BASELINE_AND_EXTRACTION.md).
- `backend-reusable`: API and business-logic extraction. Current status and security contract: [backend-reusable/CHHALA_BASELINE_AND_EXTRACTION.md](backend-reusable/CHHALA_BASELINE_AND_EXTRACTION.md).
- `supabase-reusable`: schema, RLS, Storage and RPC extraction. Current status and schema/security contract: [supabase-reusable/CHHALA_SCHEMA_AND_SECURITY_BASELINE.md](supabase-reusable/CHHALA_SCHEMA_AND_SECURITY_BASELINE.md).

These branches now document the current CHHALA main-branch baseline. They are **not yet complete runnable reusable implementations**; the source modules and executable migration set still need to be extracted and tested.

## Important schema distinction

The root `sql/01_fresh_install.sql` is a generic storefront schema using `product_media`. It is not the current CHHALA schema, which uses `product_images` and additional order, inventory, review, idempotency and abuse-protection contracts. Do not run the generic installer against CHHALA or treat it as a substitute for the CHHALA migration chain.

Before using the root SQL installer for a new client, review its grants, RLS policies, SECURITY DEFINER functions and Storage policies against the current security baseline. Do not use `sql/02_migrate_existing.sql` as a universal migration; it is a legacy migration for its documented schema only.

## Per-client isolation

- One Supabase project per client.
- One backend deployment/configuration per client unless a deliberately tenant-isolated architecture is implemented and audited.
- Separate service-role secrets, email credentials, domains, storage objects and admin allowlists.
- No client should be able to read another client's customers, orders, payment proofs, products or media.

## Credentials

- Browser: Supabase URL + publishable/anon key only.
- Backend: service-role/secret key in the server environment only.
- Never commit secrets or copy a production client configuration into a reusable template.

See [ONBOARDING_NEW_CLIENT.md](ONBOARDING_NEW_CLIENT.md) for the client setup checklist.
