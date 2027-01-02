begin;
create or replace function public.create_review_with_contact(
 p_tenant_id uuid,p_product_id text,p_display_name text,p_email text,p_rating integer,p_title text,p_body text
) returns uuid language plpgsql security definer set search_path=public,pg_temp as $$
declare review_id uuid;
begin
 if not exists(select 1 from public.tenants where id=p_tenant_id) then raise exception 'Unknown tenant'; end if;
 if p_rating<1 or p_rating>5 then raise exception 'Rating must be between 1 and 5'; end if;
 if length(trim(coalesce(p_display_name,''))) not between 2 and 80 then raise exception 'Invalid display name'; end if;
 if length(trim(coalesce(p_email,''))) not between 5 and 254 then raise exception 'Invalid email'; end if;
 if length(trim(coalesce(p_body,''))) not between 8 and 1200 then raise exception 'Invalid review body'; end if;
 if p_product_id is not null and not exists(select 1 from public.products where tenant_id=p_tenant_id and id=p_product_id and active) then raise exception 'Product not found'; end if;
 insert into public.reviews(tenant_id,product_id,display_name,rating,title,body,status)
 values(p_tenant_id,p_product_id,trim(p_display_name),p_rating,nullif(trim(coalesce(p_title,'')),''),trim(p_body),'pending')
 returning id into review_id;
 insert into public.review_contacts(tenant_id,review_id,email) values(p_tenant_id,review_id,lower(trim(p_email)));
 return review_id;
end; $$;
revoke all on function public.create_review_with_contact(uuid,text,text,text,integer,text,text) from public,anon,authenticated;
grant execute on function public.create_review_with_contact(uuid,text,text,text,integer,text,text) to service_role;

create or replace function public.admin_update_product_catalogue(
 p_tenant_id uuid,p_product_id text,p_price numeric,p_description text,p_stock_qty integer,p_reason text,p_admin_user_id uuid
) returns jsonb language plpgsql security definer set search_path=public,pg_temp as $$
declare p public.products%rowtype;
begin
 if not public.is_tenant_admin(p_tenant_id) then raise exception 'Not authorised for tenant'; end if;
 if p_price is null or p_price<0 or p_price>100000000 then raise exception 'Invalid price'; end if;
 if length(trim(coalesce(p_description,'')))<5 or length(p_description)>2000 then raise exception 'Invalid description'; end if;
 if p_stock_qty is null or p_stock_qty<0 or p_stock_qty>1000000 then raise exception 'Invalid stock'; end if;
 if length(trim(coalesce(p_reason,'')))<3 or length(p_reason)>240 then raise exception 'Stock adjustment reason required'; end if;
 select * into p from public.products where tenant_id=p_tenant_id and id=p_product_id for update;
 if not found then raise exception 'Product not found'; end if;
 update public.products set price=p_price,description=trim(p_description),stock_qty=p_stock_qty,updated_at=now()
 where tenant_id=p_tenant_id and id=p_product_id;
 if p.stock_qty<>p_stock_qty then
  insert into public.inventory_adjustments(tenant_id,product_id,previous_stock,new_stock,reason,admin_user_id)
  values(p_tenant_id,p_product_id,p.stock_qty,p_stock_qty,trim(p_reason),auth.uid());
 end if;
 return jsonb_build_object('id',p_product_id,'price',p_price,'stock_qty',p_stock_qty);
end; $$;
revoke all on function public.admin_update_product_catalogue(uuid,text,numeric,text,integer,text,uuid) from public,anon;
grant execute on function public.admin_update_product_catalogue(uuid,text,numeric,text,integer,text,uuid) to authenticated;
commit;