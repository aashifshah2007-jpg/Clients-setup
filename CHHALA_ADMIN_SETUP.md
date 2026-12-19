# CHHALA Admin Integration

The CHHALA-specific admin implementation lives in:
- Frontend: `aashifshah2007-jpg/Chhala-frontend-` branch `main`
- Backend: `aashifshah2007-jpg/Chhala-backend` branch `main`
- Supabase migration: `supabase/chhala-admin-migration.sql` in the frontend repository.

## Important: do not use the BASEIC fresh-install schema for CHHALA
CHHALA already has a different product catalogue:
- `public.products`
- `public.product_images`
- `public.admins`
- `public.reviews`
- `product-images` Storage bucket

The CHHALA backend admin endpoints are written against that schema and the existing `orders` contract. The BASEIC `sql/01_fresh_install.sql` is for a new BASEIC-style client project and must not be run over an existing CHHALA database.

## Admin authorization
1. Create the admin user in Supabase Authentication.
2. Copy the Auth user's UUID.
3. Insert the UUID into `public.admins(user_id)`.
4. The backend validates the Supabase access token and checks the UUID against this allowlist for every admin endpoint.
5. Keep `SUPABASE_SERVICE_ROLE_KEY` only in the backend host's secret environment.

## Deployment
- Deploy `admin-site/` from the CHHALA frontend as a separate static site or custom-domain root, e.g. `admin.your-domain`.
- Configure `admin-site/config.js` with the public Supabase URL, anon key and backend URL.
- Set backend `FRONTEND_URL` to both the storefront and admin origins, comma-separated.
- Configure the storefront `orders.endpoint` to the CHHALA backend URL.
- DNS, custom domain and hosting root-directory configuration are performed in the hosting provider, not GitHub.

## Reporting rules
Sales reports include only orders with payment status `Verified` and order status `Completed`. Revenue is calculated from each order item's stored unit price multiplied by quantity. Rankings are by revenue; the dashboard separately displays units sold.

## Current CHHALA media catalogue

The current storefront catalogue is based on the supplied 71-record media manifest in the frontend repository:
- 10 sellable collections across Bags, Gloves and Jackets.
- 3 editorial lookbook collections.
- Full-size image and thumbnail object paths are listed in `data/chhala-media-manifest.json`.
- Upload files to the public `product-images` Storage bucket while preserving the manifest paths.
- After the base schema and admin/order migration are in place, run `supabase/chhala-manifest-catalogue.sql` from the frontend repository.
- The migration deactivates the old sample hoodie/tee items without deleting historical orders.

See `CHHALA-MANIFEST-SETUP.md` in the frontend repository for the complete order of operations and configuration checklist. Product prices remain unset until the store owner supplies the real NPR prices; do not enable checkout until prices have been entered and tested.
