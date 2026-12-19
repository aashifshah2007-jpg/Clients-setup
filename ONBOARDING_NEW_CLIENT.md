# New client onboarding (reusable Supabase setup)

Use a **separate Supabase project for each client**. Run the fresh installer once in that client's empty project.

## 1. Create the client's services

1. Create a Supabase organization/project for the client.
2. Invite the developer account with the minimum access needed.
3. Record the Project URL and anon/publishable key for the frontend.
4. Keep the service_role/secret key server-side only (Render environment variables).
5. Create the client's Resend account and verify their sending domain when they need customer emails.

## 2. Install the database and storage

1. Open Supabase > SQL Editor > New query.
2. Paste and run `sql/01_fresh_install.sql`.
3. Confirm these tables exist: `products`, `product_media`, `orders`, `reviews`, `admins`.
4. Confirm these Storage buckets exist:
   - `product-media` — public product images, product videos, banners and lookbook media.
   - `payment-screenshots` — private payment proofs. Do not make this bucket public.

The installer is designed for a **new, empty project** and is safe to re-run. It is not a migration for a live/older schema. For an existing client project, inspect its schema and use a migration instead.

## 3. Add products and media

1. Import the client's catalogue using `products_template.csv` (or enter rows in Table Editor).
2. Upload files in Storage > `product-media`. Use consistent object paths, for example:
   - `products/hoodie-black/front.webp`
   - `products/hoodie-black/back.webp`
   - `videos/hoodie-black/demo.mp4`
   - `lookbook/winter/campaign-01.webp`
3. Add one `product_media` row per product image/video:
   - `product_id`: exact matching product ID
   - `object_path`: exact path inside `product-media` (do not paste the full public URL)
   - `media_type`: `image` or `video`
   - `alt_text`: useful image description
   - `sort_order`: 0, 1, 2...
4. The frontend gets the public URL from the bucket + `object_path`. Never hardcode each client's product-image URLs in the reusable source code.

Example row:

```sql
insert into public.product_media
  (product_id, object_path, media_type, alt_text, sort_order)
values
  ('hoodie-black', 'products/hoodie-black/front.webp', 'image', 'Black hoodie front', 0);
```

For banners/lookbook media that are not attached to a product, upload them to the same public bucket and keep their paths in the client's store configuration (or add a dedicated content table later).

## 4. Create the first admin

Follow `ADMIN_ACCOUNT_SETUP.md`. Do not enable public admin registration.

## 5. Configure the backend

Deploy the backend for this client and set the variables in `RENDER_ENV_VARS.md`. The backend uses the service_role key and is responsible for order creation and private payment-proof uploads. Never put that key in the frontend.

## 6. Configure and deploy the frontend

Set the client's branding, contact details, Supabase URL, anon/publishable key and backend URL in the frontend configuration. Product catalogue and product media should load from Supabase, not from a per-client local images folder.

Deploy the frontend to Netlify, set its exact URL in the backend's `FRONTEND_URL`, then redeploy the backend.

## 7. Test before handover

- Public visitor can see active products and their images/videos.
- Inactive products and their media are not visible to public visitors.
- Admin can add/edit products and upload/delete product media.
- Public visitor cannot upload, replace or delete product media.
- Public visitor cannot read orders or payment screenshots.
- Admin can read orders and private payment screenshots.
- Test a COD order and a bank-transfer order end-to-end.
- Test review submission and admin moderation.
- Confirm no service_role/secret key appears in frontend files or browser requests.

## Per-client values to change

Store name, logo, colours, contact details, payment QR, Supabase project URL/key, backend URL, Resend credentials, catalogue, and public media. The SQL schema and storage layout stay the same for every new client.
