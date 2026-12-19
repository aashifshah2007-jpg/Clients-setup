# Reusable client storefront setup

This repository is the repeatable setup guide and Supabase database/storage installer for client storefronts.

## Core idea

Use a separate Supabase project for each client, but keep the database schema and Storage layout consistent.

- `sql/01_fresh_install.sql` — fresh-project installer (tables, RLS, public product media bucket, private payment screenshot bucket).
- `sql/02_migrate_existing.sql` — legacy migration only; do not run on a brand-new project.
- `sql/03_anonymize_orders.sql` — optional order anonymisation utility; review its retention behaviour before enabling.
- `products_template.csv` — basic product import template.
- `ADMIN_ACCOUNT_SETUP.md` — create the first admin safely.
- `ONBOARDING_NEW_CLIENT.md` — full per-client setup checklist.
- `RENDER_ENV_VARS.md` — backend environment variables.

## Storage convention

Public bucket: `product-media`

- `products/<product-id>/front.webp`
- `products/<product-id>/back.webp`
- `videos/<product-id>/demo.mp4`
- `lookbook/<collection>/<filename>`

Private bucket: `payment-screenshots`

- Uploaded by the trusted backend using the service_role key.
- Readable only by authenticated admins through RLS.

Product media metadata belongs in `public.product_media`; save the object path, not a manually copied public URL. The frontend constructs the public URL using the Supabase Storage client.

## Security rules

- Frontend: Supabase URL + anon/publishable key only.
- Backend: service_role/secret key in server environment variables only.
- Do not make the payment screenshot bucket public.
- Do not enable public admin registration.
- Run the fresh installer only on a new, empty Supabase project.

See [ONBOARDING_NEW_CLIENT.md](ONBOARDING_NEW_CLIENT.md) to set up a client from scratch.
