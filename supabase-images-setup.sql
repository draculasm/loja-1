-- Run after supabase-schema.sql and supabase-auth-setup.sql.
-- Product images are public assets; write access is limited to Aurora staff.

alter table public.products
  add column if not exists image_urls text[] not null default '{}';

update public.products
set image_urls = array[image_url]
where image_url is not null and cardinality(image_urls) = 0;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'product-images',
  'product-images',
  true,
  5242880,
  array['image/jpeg','image/png','image/webp','image/avif']
)
on conflict (id) do update set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "Aurora staff upload product images" on storage.objects;
create policy "Aurora staff upload product images"
on storage.objects for insert to authenticated
with check (
  bucket_id = 'product-images'
  and (private.has_role('staff') or private.has_role('owner'))
);

drop policy if exists "Aurora staff delete product images" on storage.objects;
create policy "Aurora staff delete product images"
on storage.objects for delete to authenticated
using (
  bucket_id = 'product-images'
  and (private.has_role('staff') or private.has_role('owner'))
);
