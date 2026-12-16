-- Aurora Joias: initial schema for Supabase.
-- Run in the Supabase SQL Editor. The private staff_roles table is not exposed by the Data API.

create schema if not exists private;
revoke all on schema private from public, anon, authenticated;
grant usage on schema private to anon, authenticated;

create table if not exists private.staff_roles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  role text not null check (role in ('owner', 'staff')),
  created_at timestamptz not null default now()
);
alter table private.staff_roles enable row level security;
revoke all on private.staff_roles from public, anon, authenticated;

create or replace function private.has_role(required_role text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from private.staff_roles
    where user_id = (select auth.uid()) and role = required_role
  );
$$;
revoke all on function private.has_role(text) from public;
grant execute on function private.has_role(text) to anon, authenticated;

create table if not exists public.products (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  sku text unique,
  category text not null,
  description text not null default '',
  price numeric(10,2) not null check (price >= 0),
  compare_at_price numeric(10,2) check (compare_at_price is null or compare_at_price >= price),
  stock integer not null default 0 check (stock >= 0),
  image_url text,
  active boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null default '',
  phone text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.addresses (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  label text not null default 'Principal',
  recipient_name text not null,
  postal_code text not null,
  street text not null,
  number text not null,
  complement text,
  district text not null,
  city text not null,
  state text not null,
  created_at timestamptz not null default now()
);

create table if not exists public.orders (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id),
  status text not null default 'pending' check (status in ('pending','paid','processing','shipped','delivered','cancelled','refunded')),
  subtotal numeric(10,2) not null check (subtotal >= 0),
  shipping_total numeric(10,2) not null default 0 check (shipping_total >= 0),
  total numeric(10,2) not null check (total >= 0),
  shipping_address jsonb not null,
  payment_provider text,
  payment_status text not null default 'pending',
  provider_payment_id text,
  risk_status text,
  created_at timestamptz not null default now()
);

create table if not exists public.order_items (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id) on delete cascade,
  product_id uuid references public.products(id) on delete set null,
  product_name text not null,
  unit_price numeric(10,2) not null check (unit_price >= 0),
  quantity integer not null check (quantity > 0),
  created_at timestamptz not null default now()
);

alter table public.products enable row level security;
alter table public.profiles enable row level security;
alter table public.addresses enable row level security;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;

-- With automatic exposure disabled, grant only the access this storefront needs.
grant select on public.products to anon, authenticated;
grant insert, update, delete on public.products to authenticated;
grant select, insert, update on public.profiles to authenticated;
grant select, insert, update, delete on public.addresses to authenticated;
grant select, update on public.orders to authenticated;
grant select on public.order_items to authenticated;

drop policy if exists "public can read active products" on public.products;
create policy "public can read active products" on public.products
  for select to anon, authenticated using (active = true);
drop policy if exists "staff manage products" on public.products;
create policy "staff manage products" on public.products
  for all to authenticated
  using (private.has_role('staff') or private.has_role('owner'))
  with check (private.has_role('staff') or private.has_role('owner'));

drop policy if exists "customer reads own profile" on public.profiles;
create policy "customer reads own profile" on public.profiles
  for select to authenticated using (id = (select auth.uid()));
drop policy if exists "customer creates own profile" on public.profiles;
create policy "customer creates own profile" on public.profiles
  for insert to authenticated with check (id = (select auth.uid()));
drop policy if exists "customer updates own profile" on public.profiles;
create policy "customer updates own profile" on public.profiles
  for update to authenticated using (id = (select auth.uid())) with check (id = (select auth.uid()));
drop policy if exists "owner reads customer profiles" on public.profiles;
create policy "owner reads customer profiles" on public.profiles
  for select to authenticated using (private.has_role('owner'));

drop policy if exists "customer manages own addresses" on public.addresses;
create policy "customer manages own addresses" on public.addresses
  for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
drop policy if exists "owner manages addresses" on public.addresses;
create policy "owner manages addresses" on public.addresses
  for all to authenticated
  using (private.has_role('owner')) with check (private.has_role('owner'));

drop policy if exists "customer reads own orders" on public.orders;
create policy "customer reads own orders" on public.orders
  for select to authenticated using (user_id = (select auth.uid()));
drop policy if exists "owner reads all orders" on public.orders;
create policy "owner reads all orders" on public.orders
  for select to authenticated using (private.has_role('owner'));
drop policy if exists "owner updates orders" on public.orders;
create policy "owner updates orders" on public.orders
  for update to authenticated using (private.has_role('owner')) with check (private.has_role('owner'));

drop policy if exists "customer reads own order items" on public.order_items;
create policy "customer reads own order items" on public.order_items
  for select to authenticated using (
    exists (select 1 from public.orders o where o.id = order_id and o.user_id = (select auth.uid()))
  );
drop policy if exists "owner reads all order items" on public.order_items;
create policy "owner reads all order items" on public.order_items
  for select to authenticated using (private.has_role('owner'));

-- Orders are intentionally not insertable from the browser yet.
-- Add a server-side checkout function after choosing a payment provider.
-- Never add PAN (full card number) or CVV columns to this database.
