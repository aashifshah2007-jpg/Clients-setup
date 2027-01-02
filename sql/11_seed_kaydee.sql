-- Seed Kaydee tenant and assign the existing Kaydee admin.
-- Idempotent: safe to run more than once.
insert into public.tenants(slug,name,domain,config)
values ('kaydee','Kaydee Atelier','kaydee.atelier','{"currency":"NPR","collection":"Winter Affair · F/W 2026"}')
on conflict(slug) do nothing;

insert into public.tenant_admins(tenant_id,user_id)
select t.id,a.user_id from public.tenants t cross join public.kaydee_admins a
where t.slug='kaydee' on conflict do nothing;
