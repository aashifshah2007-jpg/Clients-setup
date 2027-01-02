-- Multi-tenant storefront upgrade for existing client projects.
-- Applied to Kaydee after a read-only schema/data inspection. Safe additive migration;
-- legacy kaydee_* tables and records are retained.
begin;
create extension if not exists pgcrypto;
create table if not exists public.tenants(
 id uuid primary key default gen_random_uuid(),
 slug text not null unique check(slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
 name text not null, domain text unique, config jsonb not null default '{}'::jsonb check(jsonb_typeof(config)='object'),
 created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
insert into public.tenants(slug,name,domain,config) values
('kaydee','Kaydee Atelier','kaydee.atelier','{"currency":"NPR","collection":"Winter Affair · F/W 2026"}')
on conflict(slug) do update set name=excluded.name,domain=excluded.domain,config=excluded.config;

create table if not exists public.tenant_admins(
 tenant_id uuid not null references public.tenants(id) on delete cascade,
 user_id uuid not null references auth.users(id) on delete cascade,
 created_at timestamptz not null default now(), primary key(tenant_id,user_id)
);
insert into public.tenant_admins(tenant_id,user_id)
select t.id,a.user_id from public.tenants t cross join public.kaydee_admins a where t.slug='kaydee'
on conflict do nothing;
create or replace function public.is_tenant_admin(p_tenant_id uuid)
returns boolean language sql stable security definer set search_path=public,pg_temp
as $$ select exists(select 1 from public.tenant_admins where tenant_id=p_tenant_id and user_id=(select auth.uid())); $$;
revoke all on function public.is_tenant_admin(uuid) from public;
grant execute on function public.is_tenant_admin(uuid) to anon,authenticated;

-- Keep old Kaydee data and schema intact, but assign every row to Kaydee.
alter table public.kaydee_products add column if not exists tenant_id uuid references public.tenants(id);
alter table public.kaydee_product_media add column if not exists tenant_id uuid references public.tenants(id);
alter table public.kaydee_product_enquiries add column if not exists tenant_id uuid references public.tenants(id);
alter table public.kaydee_admins add column if not exists tenant_id uuid references public.tenants(id);
update public.kaydee_products set tenant_id=(select id from public.tenants where slug='kaydee') where tenant_id is null;
update public.kaydee_product_media set tenant_id=(select id from public.tenants where slug='kaydee') where tenant_id is null;
update public.kaydee_product_enquiries set tenant_id=(select id from public.tenants where slug='kaydee') where tenant_id is null;
update public.kaydee_admins set tenant_id=(select id from public.tenants where slug='kaydee') where tenant_id is null;

-- Chhala-compatible canonical schema, with tenant_id in every tenant-owned table.
create table if not exists public.products(
 tenant_id uuid not null references public.tenants(id) on delete cascade,id text not null,
 name text not null,category text not null default 'General',price numeric(12,2) not null default 0 check(price>=0),
 description text not null default '',active boolean not null default true,stock_qty integer not null default 20 check(stock_qty>=0),
 sizes text[] not null default '{}',colors jsonb not null default '[]'::jsonb check(jsonb_typeof(colors)='array'),
 video_urls text[] not null default '{}',model_url text,created_at timestamptz not null default now(),
 updated_at timestamptz not null default now(),primary key(tenant_id,id)
);
create table if not exists public.product_media(
 id uuid primary key default gen_random_uuid(),tenant_id uuid not null references public.tenants(id) on delete cascade,
 product_id text not null,bucket_id text not null default 'product-media',object_path text not null,
 media_type text not null default 'image' check(media_type in('image','video')),alt_text text not null default '',
 sort_order integer not null default 0,created_at timestamptz not null default now(),
 foreign key(tenant_id,product_id) references public.products(tenant_id,id) on delete cascade,
 unique(tenant_id,bucket_id,object_path)
);
create table if not exists public.orders(
 tenant_id uuid not null references public.tenants(id) on delete cascade,id text not null,customer_name text not null,
 phone_number text not null,address text not null,city text not null default '',
 payment_method text not null check(payment_method in('cod','bank')),customer_note text not null default '',
 order_status text not null default 'In process' check(order_status in('In process','Completed','Returned')),
 payment_status text not null default 'In process' check(payment_status in('In process','Verified','Rejected')),
 items jsonb not null check(jsonb_typeof(items)='array'),total_amount numeric(12,2) not null check(total_amount>=0),
 screenshot_url text,screenshot_path text,inventory_reserved boolean not null default false,
 inventory_managed boolean not null default false,client_ref text,created_at timestamptz not null default now(),
 primary key(tenant_id,id),unique(tenant_id,client_ref)
);
create table if not exists public.reviews(
 id uuid primary key default gen_random_uuid(),tenant_id uuid not null references public.tenants(id) on delete cascade,
 product_id text,display_name text not null,rating integer not null check(rating between 1 and 5),title text,body text not null,
 status text not null default 'pending' check(status in('pending','approved','rejected')),created_at timestamptz not null default now(),
 foreign key(tenant_id,product_id) references public.products(tenant_id,id) on delete set null
);
create table if not exists public.review_contacts(
 tenant_id uuid not null references public.tenants(id) on delete cascade,review_id uuid primary key references public.reviews(id) on delete cascade,
 email text not null,created_at timestamptz not null default now()
);
create table if not exists public.inventory_adjustments(
 id uuid primary key default gen_random_uuid(),tenant_id uuid not null references public.tenants(id) on delete cascade,
 product_id text not null,previous_stock integer not null check(previous_stock>=0),new_stock integer not null check(new_stock>=0),
 reason text not null,admin_user_id uuid references auth.users(id),created_at timestamptz not null default now(),
 foreign key(tenant_id,product_id) references public.products(tenant_id,id)
);
create table if not exists public.storefront_settings(
 tenant_id uuid primary key references public.tenants(id) on delete cascade,settings jsonb not null default '{}'::jsonb,
 version bigint not null default 1,updated_at timestamptz not null default now(),updated_by uuid references auth.users(id)
);
create table if not exists public.storefront_content_blocks(
 id uuid primary key default gen_random_uuid(),tenant_id uuid not null references public.tenants(id) on delete cascade,
 block_key text not null,page text not null default 'home',block_type text not null default 'rich_text',
 content jsonb not null default '{}'::jsonb,sort_order integer not null default 0,published boolean not null default true,
 updated_at timestamptz not null default now(),updated_by uuid references auth.users(id),unique(tenant_id,block_key)
);
create table if not exists public.storefront_change_log(
 id bigint generated always as identity primary key,tenant_id uuid not null references public.tenants(id) on delete cascade,
 actor_user_id uuid references auth.users(id),entity_type text not null,entity_id text not null,action text not null,
 before_data jsonb,after_data jsonb,created_at timestamptz not null default now()
);
create table if not exists public.api_rate_limits(
 tenant_id uuid not null references public.tenants(id) on delete cascade,key_hash text not null,
 bucket_start timestamptz not null,request_count integer not null default 0 check(request_count>=0),
 primary key(tenant_id,key_hash,bucket_start)
);
create index if not exists products_tenant_active_category_idx on public.products(tenant_id,active,category);
create index if not exists product_media_tenant_product_idx on public.product_media(tenant_id,product_id,sort_order);
create index if not exists orders_tenant_created_idx on public.orders(tenant_id,created_at desc);
create index if not exists reviews_tenant_status_idx on public.reviews(tenant_id,status,created_at desc);

-- Import existing Kaydee products and all existing media metadata; no price/size guesses.
insert into public.products(tenant_id,id,name,category,price,description,active,stock_qty,sizes,colors)
select tenant_id,id::text,name,category,coalesce(price_npr,0),
 concat_ws(E'\n\n',description,nullif('Materials: '||materials,'Materials: '),array_to_string(details,E'\n')),
 is_active,20,sizes,coalesce((select jsonb_agg(jsonb_build_object('name',c,'hex','#8B8178')) from unnest(colors)c),'[]'::jsonb)
from public.kaydee_products on conflict(tenant_id,id) do update set name=excluded.name,category=excluded.category,
 description=excluded.description,active=excluded.active,sizes=excluded.sizes,colors=excluded.colors;
insert into public.product_media(tenant_id,product_id,bucket_id,object_path,media_type,alt_text,sort_order)
select tenant_id,product_id::text,'kaydee-product-media',object_path,'image',alt_text,sort_order
from public.kaydee_product_media on conflict(tenant_id,bucket_id,object_path) do nothing;
insert into public.storefront_settings(tenant_id,settings)
select id,config from public.tenants where slug='kaydee' on conflict(tenant_id) do nothing;

-- RLS isolation for all canonical tenant-owned tables.
do $$ declare tab text; begin
 foreach tab in array array['tenant_admins','products','product_media','orders','reviews','review_contacts',
 'inventory_adjustments','storefront_settings','storefront_content_blocks','storefront_change_log','api_rate_limits']
 loop execute format('alter table public.%I enable row level security',tab); end loop;
end $$;
alter table public.tenants enable row level security;
drop policy if exists tenants_public_active_read on public.tenants;
create policy tenants_public_active_read on public.tenants for select to anon,authenticated using(true);
drop policy if exists tenant_admins_read_self on public.tenant_admins;
create policy tenant_admins_read_self on public.tenant_admins for select to authenticated using(user_id=(select auth.uid()));
drop policy if exists products_public_read on public.products;
create policy products_public_read on public.products for select to anon,authenticated using(active);
drop policy if exists products_tenant_admin_all on public.products;
create policy products_tenant_admin_all on public.products for all to authenticated using(public.is_tenant_admin(tenant_id)) with check(public.is_tenant_admin(tenant_id));
drop policy if exists product_media_public_read on public.product_media;
create policy product_media_public_read on public.product_media for select to anon,authenticated using(exists(select 1 from public.products p where p.tenant_id=product_media.tenant_id and p.id=product_media.product_id and p.active));
drop policy if exists product_media_admin_all on public.product_media;
create policy product_media_admin_all on public.product_media for all to authenticated using(public.is_tenant_admin(tenant_id)) with check(public.is_tenant_admin(tenant_id));
drop policy if exists orders_admin_all on public.orders;
create policy orders_admin_all on public.orders for all to authenticated using(public.is_tenant_admin(tenant_id)) with check(public.is_tenant_admin(tenant_id));
drop policy if exists reviews_public_read on public.reviews;
create policy reviews_public_read on public.reviews for select to anon,authenticated using(status='approved' or public.is_tenant_admin(tenant_id));
drop policy if exists reviews_public_insert on public.reviews;
create policy reviews_public_insert on public.reviews for insert to anon,authenticated with check(status='pending');
drop policy if exists reviews_admin_update on public.reviews;
create policy reviews_admin_update on public.reviews for update to authenticated using(public.is_tenant_admin(tenant_id)) with check(public.is_tenant_admin(tenant_id));
drop policy if exists review_contacts_admin_all on public.review_contacts;
create policy review_contacts_admin_all on public.review_contacts for all to authenticated using(public.is_tenant_admin(tenant_id)) with check(public.is_tenant_admin(tenant_id));
drop policy if exists inventory_admin_all on public.inventory_adjustments;
create policy inventory_admin_all on public.inventory_adjustments for all to authenticated using(public.is_tenant_admin(tenant_id)) with check(public.is_tenant_admin(tenant_id));
drop policy if exists settings_public_read on public.storefront_settings;
create policy settings_public_read on public.storefront_settings for select to anon,authenticated using(true);
drop policy if exists settings_admin_all on public.storefront_settings;
create policy settings_admin_all on public.storefront_settings for all to authenticated using(public.is_tenant_admin(tenant_id)) with check(public.is_tenant_admin(tenant_id));
drop policy if exists blocks_public_read on public.storefront_content_blocks;
create policy blocks_public_read on public.storefront_content_blocks for select to anon,authenticated using(published);
drop policy if exists blocks_admin_all on public.storefront_content_blocks;
create policy blocks_admin_all on public.storefront_content_blocks for all to authenticated using(public.is_tenant_admin(tenant_id)) with check(public.is_tenant_admin(tenant_id));
drop policy if exists changelog_admin_read on public.storefront_change_log;
create policy changelog_admin_read on public.storefront_change_log for select to authenticated using(public.is_tenant_admin(tenant_id));
drop policy if exists rate_limit_service_only on public.api_rate_limits;
create policy rate_limit_service_only on public.api_rate_limits for all to service_role using(true) with check(true);

revoke all on public.tenants,public.tenant_admins,public.products,public.product_media,public.orders,public.reviews,
 public.review_contacts,public.inventory_adjustments,public.storefront_settings,public.storefront_content_blocks,
 public.storefront_change_log,public.api_rate_limits from anon,authenticated;
grant select on public.tenants,public.products,public.product_media,public.reviews,public.storefront_settings,public.storefront_content_blocks to anon,authenticated;
grant insert on public.reviews to anon,authenticated;
grant select on public.tenant_admins to authenticated;
grant insert,update,delete on public.products,public.product_media to authenticated;
grant update,delete on public.reviews to authenticated;
grant select,update on public.orders to authenticated;
grant select,insert,update,delete on public.review_contacts,public.inventory_adjustments,public.storefront_settings,public.storefront_content_blocks to authenticated;
grant select on public.storefront_change_log to authenticated;
grant all on public.api_rate_limits to service_role;
grant usage,select on sequence public.storefront_change_log_id_seq to authenticated;

insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('product-media','product-media',true,52428800,array['image/jpeg','image/png','image/webp','image/avif','image/gif','video/mp4','video/webm','video/quicktime'])
on conflict(id) do update set public=true,file_size_limit=excluded.file_size_limit,allowed_mime_types=excluded.allowed_mime_types;
drop policy if exists tenant_media_public_read on storage.objects;
create policy tenant_media_public_read on storage.objects for select to anon,authenticated using(bucket_id='product-media');
drop policy if exists tenant_media_admin_insert on storage.objects;
create policy tenant_media_admin_insert on storage.objects for insert to authenticated with check(bucket_id='product-media' and exists(select 1 from public.tenants t where t.slug=(storage.foldername(name))[1] and public.is_tenant_admin(t.id)));
drop policy if exists tenant_media_admin_update on storage.objects;
create policy tenant_media_admin_update on storage.objects for update to authenticated using(bucket_id='product-media' and exists(select 1 from public.tenants t where t.slug=(storage.foldername(name))[1] and public.is_tenant_admin(t.id))) with check(bucket_id='product-media' and exists(select 1 from public.tenants t where t.slug=(storage.foldername(name))[1] and public.is_tenant_admin(t.id)));
drop policy if exists tenant_media_admin_delete on storage.objects;
create policy tenant_media_admin_delete on storage.objects for delete to authenticated using(bucket_id='product-media' and exists(select 1 from public.tenants t where t.slug=(storage.foldername(name))[1] and public.is_tenant_admin(t.id)));
commit;
