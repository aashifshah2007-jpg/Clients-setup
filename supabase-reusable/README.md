# Supabase reusable

This branch is the target for reusable database schema, Auth, Storage, policies and migrations for client storefronts.

## Current status

The branch contains the CHHALA schema/security baseline in [CHHALA_SCHEMA_AND_SECURITY_BASELINE.md](CHHALA_SCHEMA_AND_SECURITY_BASELINE.md), but it is **not yet a complete executable migration set**. Do not run it as SQL.

## Current source of truth

- Backend: https://github.com/aashifshah2007-jpg/Chhala-backend (main, `49b0ac048edd57a33f2b652bd3ae99d08f73cca6`)
- Frontend: https://github.com/aashifshah2007-jpg/Chhala-frontend- (main, `ecd4d30d0df141e0b1fd04802a60ec2d50a32886`)

## Critical compatibility rule

CHHALA uses `products`, `product_images`, `orders`, `reviews`, `admins`, inventory/review-contact/rate-limit tables, privileged RPCs and the `product-images` / `payment-screenshots` buckets. The root generic `sql/01_fresh_install.sql` defines a different `product_media` schema and must not be run against CHHALA.

## Security

- Browser: public Supabase URL + publishable/anon key only.
- Backend: service-role/secret key only, held in server environment variables.
- Public product media only in the public bucket; payment evidence remains private.
- RLS on every exposed table, least-privilege grants and explicit RPC EXECUTE permissions.
- Admin authorization is verified by the backend against Supabase Auth and the admins allowlist.

See the baseline document for the complete table/RPC/storage inventory and migration work. Build and test an ordered migration set on a disposable client project before production use.
