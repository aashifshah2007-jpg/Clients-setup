# Creating the client's first admin

The reusable installer uses the `public.admins` table. An admin is a Supabase Auth user whose UUID is present in that table.

1. Supabase > Authentication > Users > **Add user > Create new user**.
2. Enter the client's email and a strong password. Confirm the user if required.
3. Copy the user's UUID.
4. In Supabase > SQL Editor, run (replace the UUID):

```sql
insert into public.admins (user_id)
values ('00000000-0000-0000-0000-000000000000')
on conflict (user_id) do nothing;
```

5. Sign in at the admin interface. The frontend's `public.is_admin()` check should now return true for that user.

You can disable public email signups in Authentication settings if customers do not need accounts. This is recommended for a storefront that uses guest checkout.

**Security:** the browser cannot insert or update rows in `public.admins`. Only a trusted project owner/developer should add admin UUIDs. Never expose the Supabase service_role/secret key in HTML or JavaScript.
