# CHHALA Admin Integration

The CHHALA-specific admin implementation lives in:
- Frontend: `aashifshah2007-jpg/Chhala-frontend-` branch `feat/chhala-admin-dashboard`
- Backend: `aashifshah2007-jpg/Chhala-backend` branch `feat/chhala-admin-api`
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
