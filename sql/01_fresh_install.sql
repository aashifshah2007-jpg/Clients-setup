-- =====================================================================
-- REUSABLE STOREFRONT: FRESH SUPABASE INSTALL
-- Run ONCE in a brand-new Supabase project:
-- Supabase Dashboard > SQL Editor > New query > paste > Run.
--
-- Storage design:
--   product-media       PUBLIC: product photos/videos, banners, lookbook
--   payment-screenshots PRIVATE: customer payment proofs
--
-- Product media is stored as object paths in public.product_media.
-- The frontend builds public URLs with Supabase Storage getPublicUrl().
--
-- Security:
--   * Visitors can read active products, their media, and approved reviews.
--   * Visitors can submit pending reviews.
--   * Only admins can manage catalogue/reviews and read orders/screenshots.
--   * Order creation and private screenshot uploads should go through the
--     trusted backend using the service_role key (server-side only).
--   * Never expose the service_role key in frontend code.
--
-- Safe to re-run: uses IF NOT EXISTS / policy replacement. Does not drop data.
-- =====================================================================

create extension if not exists pgcrypto;

-- 1. CATALOGUE ---------------------------------------------------------

create table if not exists public.products (
  id          text primary key check (char_length(id) between 1 and 100),
  name        text not null check (char_length(name) between 1 and 200),
  category    text not null default 'General',
  description text not null default '',
  price       numeric(12,2) not null check (price >= 0),
  active      boolean not null default true,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

create table if not exists public.product_media (
  id          uuid primary key default gen_random_uuid(),
  product_id  text not null references public.products(id) on delete cascade,
  object_path text not null unique,
  media_type  text not null default 'image'
              check (media_type in ('image', 'video')),
  alt_text    text not null default '',
  sort_order  integer not null default 0,
  created_at  timestamptz not null default now()
);

create index if not exists products_active_category_idx
  on public.products (active, category);
create index if not exists product_media_product_sort_idx
  on public.product_media (product_id, sort_order);

-- 2. ORDERS ------------------------------------------------------------
-- Compatible with the reusable COD / bank-transfer backend contract.

create table if not exists public.orders (
  id              text primary key,
  customer_name   text not null,
  phone_number    text not null,
  address         text not null,
  city            text not null default '',
  payment_method  text not null
                  check (payment_method in ('cod', 'bank')),
  customer_note   text not null default '',
  order_status    text not null default 'In process'
                  check (order_status in ('In process', 'Completed', 'Returned')),
  payment_status  text not null default 'In process'
                  check (payment_status in ('In process', 'Verified', 'Rejected')),
  items           jsonb not null check (jsonb_typeof(items) = 'array'),
  total_amount    numeric(12,2) not null check (total_amount >= 0),
  screenshot_url  text,
  screenshot_path text,
  created_at      timestamptz not null default now()
);

create index if not exists orders_created_at_idx
  on public.orders (created_at desc);
create index if not exists orders_status_idx
  on public.orders (order_status, payment_status);

-- 3. REVIEWS -----------------------------------------------------------

create table if not exists public.reviews (
  id           uuid primary key default gen_random_uuid(),
  display_name text not null,
  rating       integer not null check (rating between 1 and 5),
  body         text not null check (char_length(body) between 1 and 2000),
  status       text not null default 'pending'
               check (status in ('pending', 'approved', 'rejected')),
  created_at   timestamptz not null default now()
);

create index if not exists reviews_status_created_idx
  on public.reviews (status, created_at desc);

-- 4. ADMIN USERS -------------------------------------------------------
-- Create the Auth user in Dashboard > Authentication > Users first,
-- then insert that user's UUID into public.admins (see ADMIN_ACCOUNT_SETUP.md).

create table if not exists public.admins (
  user_id    uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

alter table public.admins enable row level security;

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.admins
    where user_id = (select auth.uid())
  );
$$;

revoke all on function public.is_admin() from public;
grant execute on function public.is_admin() to anon, authenticated;

-- 5. ROW LEVEL SECURITY: TABLES ---------------------------------------

alter table public.products enable row level security;
alter table public.product_media enable row level security;
alter table public.orders enable row level security;
alter table public.reviews enable row level security;

-- Start from explicit browser grants. Backend service_role bypasses RLS.
revoke all on public.products, public.product_media, public.orders,
  public.reviews, public.admins from anon, authenticated;

grant select on public.products, public.product_media, public.reviews to anon, authenticated;
grant insert on public.reviews to anon, authenticated;
-- Admin capabilities are still restricted by the RLS policies below.
grant insert, update, delete on public.products, public.product_media to authenticated;
grant update, delete on public.reviews to authenticated;
grant select, update on public.orders to authenticated;
grant select on public.admins to authenticated;

-- Products: public sees active products; admins see and manage all.
drop policy if exists "Public read active products" on public.products;
create policy "Public read active products"
  on public.products for select to anon, authenticated
  using (active or public.is_admin());

drop policy if exists "Admins manage products" on public.products;
create policy "Admins manage products"
  on public.products for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

-- Media rows: only media belonging to active products is public.
drop policy if exists "Public read active product media" on public.product_media;
create policy "Public read active product media"
  on public.product_media for select to anon, authenticated
  using (
    public.is_admin()
    or exists (
      select 1 from public.products p
      where p.id = product_media.product_id and p.active = true
    )
  );

drop policy if exists "Admins manage product media rows" on public.product_media;
create policy "Admins manage product media rows"
  on public.product_media for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

-- Reviews: public reads approved reviews and may submit pending reviews.
drop policy if exists "Public read approved reviews" on public.reviews;
create policy "Public read approved reviews"
  on public.reviews for select to anon, authenticated
  using (status = 'approved' or public.is_admin());

drop policy if exists "Public submit pending reviews" on public.reviews;
create policy "Public submit pending reviews"
  on public.reviews for insert to anon, authenticated
  with check (status = 'pending');

drop policy if exists "Admins update reviews" on public.reviews;
create policy "Admins update reviews"
  on public.reviews for update to authenticated
  using (public.is_admin()) with check (public.is_admin());

drop policy if exists "Admins delete reviews" on public.reviews;
create policy "Admins delete reviews"
  on public.reviews for delete to authenticated
  using (public.is_admin());

-- Orders: no browser inserts. Trusted backend creates orders with service_role.
drop policy if exists "Admins read orders" on public.orders;
create policy "Admins read orders"
  on public.orders for select to authenticated
  using (public.is_admin());

drop policy if exists "Admins update orders" on public.orders;
create policy "Admins update orders"
  on public.orders for update to authenticated
  using (public.is_admin()) with check (public.is_admin());

-- Admin list: each authenticated user can see only their own admin row.
drop policy if exists "Users read own admin row" on public.admins;
create policy "Users read own admin row"
  on public.admins for select to authenticated
  using (user_id = (select auth.uid()) or public.is_admin());

-- 6. STORAGE BUCKETS ---------------------------------------------------

-- Public storefront media. Keep customer/private documents out of this bucket.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'product-media',
  'product-media',
  true,
  52428800,
  array[
    'image/jpeg', 'image/png', 'image/webp', 'image/avif', 'image/gif',
    'video/mp4', 'video/webm', 'video/quicktime'
  ]
)
on conflict (id) do update
set public = true,
    file_size_limit = excluded.file_size_limit,
    allowed_mime_types = excluded.allowed_mime_types;

-- Private payment proofs. Backend uploads with service_role; admins can view.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'payment-screenshots',
  'payment-screenshots',
  false,
  5242880,
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do update
set public = false,
    file_size_limit = excluded.file_size_limit,
    allowed_mime_types = excluded.allowed_mime_types;

-- Anyone may fetch public catalogue media. Only admins may upload/change/delete.
drop policy if exists "Public view product media files" on storage.objects;
create policy "Public view product media files"
  on storage.objects for select to anon, authenticated
  using (bucket_id = 'product-media');

drop policy if exists "Admins upload product media files" on storage.objects;
create policy "Admins upload product media files"
  on storage.objects for insert to authenticated
  with check (bucket_id = 'product-media' and public.is_admin());

drop policy if exists "Admins update product media files" on storage.objects;
create policy "Admins update product media files"
  on storage.objects for update to authenticated
  using (bucket_id = 'product-media' and public.is_admin())
  with check (bucket_id = 'product-media' and public.is_admin());

drop policy if exists "Admins delete product media files" on storage.objects;
create policy "Admins delete product media files"
  on storage.objects for delete to authenticated
  using (bucket_id = 'product-media' and public.is_admin());

-- Payment proofs remain private. No anon/public read policy is created.
drop policy if exists "Admins read payment screenshots" on storage.objects;
create policy "Admins read payment screenshots"
  on storage.objects for select to authenticated
  using (bucket_id = 'payment-screenshots' and public.is_admin());

-- 7. FINISH ------------------------------------------------------------
-- After this script:
--   1. Create the first Auth user.
--   2. Add its UUID to public.admins (see ADMIN_ACCOUNT_SETUP.md).
--   3. Upload each product file to product-media, e.g.:
--        products/<product-id>/front.webp
--        products/<product-id>/back.webp
--        videos/<product-id>/demo.mp4
--   4. Insert a matching row into public.product_media with object_path.
--   5. Configure the frontend with the project's URL + anon/publishable key.
--      Never use the service_role key in the browser.
-- =====================================================================
