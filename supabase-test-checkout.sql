-- Run in the Supabase SQL Editor after supabase-schema.sql and supabase-auth-setup.sql.
-- Creates test orders only. It never accepts or stores card numbers or CVV.

create or replace function public.create_test_order(p_items jsonb, p_address jsonb, p_payment_method text)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_order_id uuid := gen_random_uuid();
  v_total numeric(10,2) := 0;
  v_item record;
  v_product record;
begin
  if v_user_id is null then
    raise exception 'Entre na sua conta para concluir o pedido de teste.';
  end if;
  if p_items is null or jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) = 0 then
    raise exception 'A sacola está vazia.';
  end if;
  if jsonb_typeof(p_address) <> 'object' then
    raise exception 'Endereço inválido.';
  end if;
  if p_payment_method is null or p_payment_method not in ('card_test', 'pix_test') then
    raise exception 'Método de pagamento de teste inválido.';
  end if;

  for v_item in
    select x.product_id, x.quantity
    from jsonb_to_recordset(p_items) as x(product_id uuid, quantity integer)
  loop
    if v_item.quantity is null or v_item.quantity < 1 or v_item.quantity > 20 then
      raise exception 'Quantidade inválida.';
    end if;
    select p.id, p.name, p.price into v_product
      from public.products p
      where p.id = v_item.product_id and p.active = true;
    if not found then
      raise exception 'Um produto da sacola não está mais disponível.';
    end if;
    v_total := v_total + (v_product.price * v_item.quantity);
  end loop;

  insert into public.orders (
    id, user_id, status, subtotal, shipping_total, total, shipping_address,
    payment_provider, payment_status, provider_payment_id, risk_status
  ) values (
    v_order_id, v_user_id, 'pending', v_total, 0, v_total, p_address,
    'test', 'simulated_' || p_payment_method, 'TEST-' || left(v_order_id::text, 8), 'not_checked_test'
  );

  for v_item in
    select x.product_id, x.quantity
    from jsonb_to_recordset(p_items) as x(product_id uuid, quantity integer)
  loop
    select p.id, p.name, p.price into v_product
      from public.products p
      where p.id = v_item.product_id and p.active = true;
    insert into public.order_items (order_id, product_id, product_name, unit_price, quantity)
    values (v_order_id, v_product.id, v_product.name, v_product.price, v_item.quantity);
  end loop;

  return v_order_id;
end;
$$;

revoke all on function public.create_test_order(jsonb, jsonb, text) from public, anon;
grant execute on function public.create_test_order(jsonb, jsonb, text) to authenticated;
