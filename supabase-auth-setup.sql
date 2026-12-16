-- Apply after supabase-schema.sql.
-- Adds a safe way for the signed-in panel to discover its own staff role.

alter table public.profiles add column if not exists email text;

create or replace function public.current_staff_role()
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select role from private.staff_roles where user_id = (select auth.uid()) limit 1;
$$;
revoke all on function public.current_staff_role() from public, anon;
grant execute on function public.current_staff_role() to authenticated;

create or replace function public.handle_new_aurora_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, full_name, email)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'full_name', ''),
    new.email
  )
  on conflict (id) do update set email = excluded.email;
  return new;
end;
$$;
revoke all on function public.handle_new_aurora_user() from public, anon, authenticated;

drop trigger if exists on_auth_user_created_aurora on auth.users;
create trigger on_auth_user_created_aurora
  after insert or update of email on auth.users
  for each row execute function public.handle_new_aurora_user();

-- After creating your own account, assign the owner role in the SQL Editor.
-- Replace EMAIL_DO_PROPRIETARIO with the email used for the Aurora login.
-- Never assign this role through the browser or allow users to edit staff_roles.
--
-- insert into private.staff_roles (user_id, role)
-- select id, 'owner' from auth.users where email = 'EMAIL_DO_PROPRIETARIO'
-- on conflict (user_id) do update set role = 'owner';
