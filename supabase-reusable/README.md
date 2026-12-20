# Supabase reusable

This branch contains the reusable database, Auth, Storage, policies, and migrations for client storefronts.

## Source of truth for the reference implementation

- Frontend repository: https://github.com/aashifshah2007-jpg/Chhala-frontend-
- Reference branch: `refactor/client-setup-and-project-structure`
- Reference commit: `bf0976d45459a5460a2cfdf7aff8bcd6bb0023ff`
- Backend repository: https://github.com/aashifshah2007-jpg/Chhala-backend
- Reference branch: `refactor/client-setup-and-project-structure`
- Reference commit: `96027eee6166341345cb747d7c8a681a4d875dc7`

## Critical compatibility rule

The existing CHHALA database is not interchangeable with the separate BASEIC-style installer currently in the parent Clients-setup repository. CHHALA uses its own products, product_images, admins, reviews, orders, storefront settings, inventory, and product-images Storage contracts. Do not run the BASEIC fresh-install SQL against an existing CHHALA project.

## Required preservation

Preserve every table, column, index, trigger, function/RPC, RLS policy, Storage bucket, and migration needed by the backend and frontend. Add migrations for changes; never silently assume a schema change.

## Reusable setup goal

A new client should be able to create a fresh Supabase project, run the documented ordered migrations, configure the public frontend key and server-only service-role key, then add their own images and product data. No CHHALA sample products, brand content, URLs, or credentials should be seeded.

## Security

- Browser: publishable/anon key only.
- Backend: service-role/secret key only.
- Private payment evidence stays in a private bucket.
- Public users must not read orders or private payment evidence.
- Admin access must be allowlisted/role-controlled; never enable public admin registration.

## Completion checks

- Fresh-project installation succeeds in documented order.
- Existing CHHALA data is not modified by the reusable installer.
- RLS and Storage access tests cover public, authenticated, and admin roles.
- Backend RPC dependencies are included and documented.
