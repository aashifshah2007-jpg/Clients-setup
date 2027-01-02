-- Tenant-scoped order, inventory and payment-proof operations.
begin;
create or replace function public.create_order_with_stock(
 p_tenant_id uuid,p_id text,p_customer_name text,p_phone_number text,p_address text,p_city text,
 p_payment_method text,p_customer_note text,p_items jsonb,p_total_amount numeric,p_screenshot_path text,p_client_ref text
) returns jsonb language plpgsql security definer set search_path=public,pg_temp as $$
declare line record; changed integer; existing_id text;
begin
 if not exists(select 1 from public.tenants where id=p_tenant_id) then raise exception 'Unknown tenant'; end if;
 if p_items is null or jsonb_typeof(p_items)<>'array' or jsonb_array_length(p_items)=0 then raise exception 'Invalid order items'; end if;
 if p_payment_method not in ('cod','bank') or p_total_amount is null or p_total_amount<0 then raise exception 'Invalid order'; end if;
 if p_client_ref is not null then
  select id into existing_id from public.orders where tenant_id=p_tenant_id and client_ref=p_client_ref;
  if found then return jsonb_build_object('order_id',existing_id,'created',false); end if;
 end if;
 for line in select item->>'id' product_id,sum((item->>'qty')::integer)::integer qty from jsonb_array_elements(p_items)e(item) group by item->>'id' order by item->>'id'
 loop
  if line.product_id is null or line.qty<1 or line.qty>100 then raise exception 'Invalid product quantity'; end if;
  update public.products set stock_qty=stock_qty-line.qty where tenant_id=p_tenant_id and id=line.product_id and active and stock_qty>=line.qty;
  get diagnostics changed=row_count; if changed<>1 then raise exception 'Insufficient stock or unavailable product'; end if;
 end loop;
 insert into public.orders(tenant_id,id,customer_name,phone_number,address,city,payment_method,customer_note,items,total_amount,screenshot_path,inventory_reserved,inventory_managed,client_ref)
 values(p_tenant_id,p_id,p_customer_name,p_phone_number,p_address,coalesce(p_city,''),p_payment_method,coalesce(p_customer_note,''),p_items,p_total_amount,p_screenshot_path,true,true,p_client_ref);
 return jsonb_build_object('order_id',p_id,'created',true);
end; $$;
revoke all on function public.create_order_with_stock(uuid,text,text,text,text,text,text,text,jsonb,numeric,text,text) from public,anon,authenticated;
grant execute on function public.create_order_with_stock(uuid,text,text,text,text,text,text,text,jsonb,numeric,text,text) to service_role;
create or replace function public.admin_set_product_stock(p_tenant_id uuid,p_product_id text,p_stock_qty integer,p_reason text,p_admin_user_id uuid)
returns jsonb language plpgsql security definer set search_path=public,pg_temp as $$
declare previous integer;
begin
 if not public.is_tenant_admin(p_tenant_id) then raise exception 'Not authorised for tenant'; end if;
 if p_stock_qty<0 or p_stock_qty>1000000 or length(trim(coalesce(p_reason,'')))<3 or length(p_reason)>240 then raise exception 'Invalid stock adjustment'; end if;
 select stock_qty into previous from public.products where tenant_id=p_tenant_id and id=p_product_id for update;
 if not found then raise exception 'Product not found'; end if;
 update public.products set stock_qty=p_stock_qty where tenant_id=p_tenant_id and id=p_product_id;
 if previous<>p_stock_qty then insert into public.inventory_adjustments(tenant_id,product_id,previous_stock,new_stock,reason,admin_user_id) values(p_tenant_id,p_product_id,previous,p_stock_qty,trim(p_reason),auth.uid()); end if;
 return jsonb_build_object('product_id',p_product_id,'previous_stock',previous,'stock_qty',p_stock_qty);
end; $$;
revoke all on function public.admin_set_product_stock(uuid,text,integer,text,uuid) from public,anon;
grant execute on function public.admin_set_product_stock(uuid,text,integer,text,uuid) to authenticated;
create or replace function public.admin_set_order_payment_status(p_tenant_id uuid,p_order_id text,p_payment_status text)
returns jsonb language plpgsql security definer set search_path=public,pg_temp as $$
declare o public.orders%rowtype; line record; changed integer;
begin
 if not public.is_tenant_admin(p_tenant_id) then raise exception 'Not authorised for tenant'; end if;
 if p_payment_status not in ('In process','Verified','Rejected') then raise exception 'Invalid payment status'; end if;
 select * into o from public.orders where tenant_id=p_tenant_id and id=p_order_id for update;
 if not found then raise exception 'Order not found'; end if;
 if p_payment_status='Rejected' and o.inventory_managed and o.inventory_reserved then
  for line in select item->>'id' product_id,sum((item->>'qty')::integer)::integer qty from jsonb_array_elements(o.items)e(item) group by item->>'id' order by item->>'id'
  loop update public.products set stock_qty=stock_qty+line.qty where tenant_id=p_tenant_id and id=line.product_id; get diagnostics changed=row_count; if changed<>1 then raise exception 'Could not release stock'; end if; end loop;
  update public.orders set payment_status=p_payment_status,inventory_reserved=false where tenant_id=p_tenant_id and id=p_order_id;
 else update public.orders set payment_status=p_payment_status where tenant_id=p_tenant_id and id=p_order_id; end if;
 return jsonb_build_object('id',p_order_id,'payment_status',p_payment_status);
end; $$;
revoke all on function public.admin_set_order_payment_status(uuid,text,text) from public,anon;
grant execute on function public.admin_set_order_payment_status(uuid,text,text) to authenticated;
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('payment-screenshots','payment-screenshots',false,5242880,array['image/jpeg','image/png','image/webp'])
on conflict(id) do update set public=false,file_size_limit=excluded.file_size_limit,allowed_mime_types=excluded.allowed_mime_types;
drop policy if exists tenant_payment_admin_read on storage.objects;
create policy tenant_payment_admin_read on storage.objects for select to authenticated using(bucket_id='payment-screenshots' and exists(select 1 from public.tenants t where t.slug=(storage.foldername(name))[1] and public.is_tenant_admin(t.id)));
drop policy if exists tenant_payment_admin_delete on storage.objects;
create policy tenant_payment_admin_delete on storage.objects for delete to authenticated using(bucket_id='payment-screenshots' and exists(select 1 from public.tenants t where t.slug=(storage.foldername(name))[1] and public.is_tenant_admin(t.id)));
commit;