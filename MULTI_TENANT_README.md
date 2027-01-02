# Reusable multi-tenant storefront backend

This branch contains the tenant-aware Supabase schema used by Kaydee and future demo/client storefronts.

## Architecture
A single Supabase project can host multiple storefronts. Every tenant-owned row has a `tenant_id` foreign key. Admin permissions are memberships in `tenant_admins`, scoped to a tenant. RLS policies use `is_tenant_admin(tenant_id)`; never trust a client-supplied tenant ID without RLS.

Canonical Chhala-compatible tables:
- `tenants`, `tenant_admins`
- `products`, `product_media`, `orders`
- `reviews`, `review_contacts`
- `inventory_adjustments`
- `storefront_settings`, `storefront_content_blocks`, `storefront_change_log`
- `api_rate_limits`

Kaydee's original `kaydee_*` tables remain intact for backwards compatibility. Its 9 product records and 20 media metadata records are copied into the canonical tables; product prices/sizes remain unconfirmed rather than being fabricated. Its original admin is added to `tenant_admins`.

## Install / upgrade
- Existing Kaydee project: run `sql/10_multi_tenant_upgrade.sql` once after backing up the project.
- New empty project: first run `sql/01_fresh_install.sql` only if you need the legacy baseline, then adapt with the tenant migration. Prefer a clean tenant-aware baseline for brand-new projects; do not run the legacy installer after this migration.
- Verify with Supabase Table Editor and Security Advisor after applying.

## Add a tenant
1. Insert a tenant:
```sql
insert into public.tenants(slug,name,domain,config)
values ('new-brand','New Brand','shop.example.com','{"currency":"NPR"}');
```
2. Add each admin user after creating the user in Supabase Auth:
```sql
insert into public.tenant_admins(tenant_id,user_id)
select id,'AUTH-USER-UUID'::uuid from public.tenants where slug='new-brand';
```
3. Set frontend public config: `tenantSlug: "new-brand"`, the shared Supabase URL and publishable key.
4. Every frontend query must resolve the tenant row by slug and include `tenant_id=eq.<tenant UUID>`; do not rely on filtering alone for security—RLS is mandatory.
5. Upload public media under `new-brand/products/<product-id>/...` in the shared `product-media` bucket. Private payment proofs belong in a separate private bucket and must be handled by a trusted backend.
6. Seed product rows with the same tenant_id. Never reuse another tenant's product IDs without tenant scoping.

## Storage
The new public `product-media` bucket uses the first folder segment as tenant slug for admin upload/update/delete checks. Public read is intended for catalogue imagery only. Payment screenshots must remain in a private bucket with admin-only reads and server-side uploads.

## Security / implementation notes
- Browser config contains only Supabase URL and publishable/anon key.
- Service-role/secret keys stay in trusted server environment variables.
- Order creation, stock reservation, payment proof upload, rate limiting and admin status changes must be performed by tenant-aware server/RPC functions. Do not expose direct anonymous order inserts.
- Every new RPC must take or derive tenant identity, validate that the tenant exists, and scope all reads/writes by tenant_id.
- The existing Chhala RPCs are not copied verbatim here; their tenant-aware equivalents must be implemented before enabling checkout and stock-management endpoints in production.
- Test cross-tenant reads, writes, storage operations and admin access with two tenants before production use.
