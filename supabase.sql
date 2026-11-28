-- ============================================================
-- VEVALA STYLE — Schema completo para Supabase (v5)
-- Cola tudo no SQL Editor do Supabase e clica em RUN.
-- Pode correr várias vezes sem estragar nada (também atualiza a v1).
-- ============================================================

create extension if not exists "pgcrypto";

-- ---------- CATEGORIAS (100% geridas pelo admin) ----------
create table if not exists categories (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  slug text,
  image_url text,
  position int default 0,
  active boolean default true,
  created_at timestamptz default now()
);

-- ---------- PRODUTOS ----------
create table if not exists products (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  description text,
  price numeric not null default 0,
  old_price numeric,
  category_id uuid references categories(id) on delete set null,
  images text[] default '{}',          -- até 5 imagens
  video_url text,                      -- 1 vídeo
  sizes text[] default '{}',
  colors text[] default '{}',
  stock int default 0,
  featured boolean default false,
  active boolean default true,
  created_at timestamptz default now()
);

-- ---------- BANNERS ----------
create table if not exists banners (
  id uuid primary key default gen_random_uuid(),
  title text,
  subtitle text,
  button_text text,
  link text,
  image_url text,
  position int default 0,
  active boolean default true,
  created_at timestamptz default now()
);

-- ---------- CLIENTES ----------
create table if not exists customers (
  id uuid primary key default gen_random_uuid(),
  name text,
  phone text unique,
  address text,
  orders_count int default 0,
  total_spent numeric default 0,
  created_at timestamptz default now()
);

-- ---------- CUPÕES ----------
create table if not exists coupons (
  id uuid primary key default gen_random_uuid(),
  code text unique not null,
  type text default 'percent' check (type in ('percent','fixed')),
  value numeric not null default 0,
  min_total numeric default 0,
  active boolean default true,
  uses int default 0,
  created_at timestamptz default now()
);

-- ---------- PEDIDOS ----------
create table if not exists orders (
  id uuid primary key default gen_random_uuid(),
  code text,
  customer_name text,
  customer_phone text,
  address text,
  notes text,
  items jsonb default '[]',
  subtotal numeric default 0,
  discount numeric default 0,
  total numeric default 0,
  coupon_code text,
  status text default 'novo' check (status in ('novo','confirmado','enviado','entregue','cancelado')),
  created_at timestamptz default now()
);
-- novidades v2 (seguro correr em bases já existentes)
alter table orders add column if not exists shipping numeric default 0;
alter table orders add column if not exists payment_method text;
alter table orders add column if not exists stock_applied boolean default false;
alter table orders add column if not exists zone text;

-- ---------- ZONAS DE ENTREGA (taxa por zona, geridas no admin) ----------
create table if not exists delivery_zones (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  fee numeric not null default 0,
  position int default 0,
  active boolean default true,
  created_at timestamptz default now()
);
-- zonas de entrega de Waku Kungo (valores provisórios: muda no admin > Entregas)
delete from delivery_zones where name like 'Luanda%';
insert into delivery_zones(name, fee, position)
select v.name, v.fee, v.pos from (values
  ('Waku Kungo - Centro da cidade',1500,1),
  ('Waku Kungo - Bairros e arredores',2500,2),
  ('Outras localidades do Kuanza Sul',4000,3)
) as v(name,fee,pos)
where not exists (select 1 from delivery_zones);

-- ---------- FORMAS DE PAGAMENTO (com logo, geridas no admin) ----------
create table if not exists payment_methods (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  image_url text,
  kind text default 'wallet',
  bank text,
  account text,
  holder text,
  note text,
  position int default 0,
  active boolean default true,
  created_at timestamptz default now()
);
-- ---------- OPINIÕES DE CLIENTES (aparecem na loja) ----------
create table if not exists testimonials (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  text text not null,
  rating int default 5 check (rating between 1 and 5),
  active boolean default true,
  created_at timestamptz default now()
);

-- ---------- LISTA VIP (números captados na loja) ----------
create table if not exists leads (
  id uuid primary key default gen_random_uuid(),
  phone text unique not null,
  created_at timestamptz default now()
);
-- novidade v5: marcar quem já foi adicionado ao grupo VIP de WhatsApp
alter table leads add column if not exists added boolean default false;

-- ---------- CONFIGURAÇÕES (uma linha por chave) ----------
create table if not exists settings (
  key text primary key,
  value text
);

insert into settings(key, value) values
  ('store_name','Vevala Style'),
  ('slogan','Elegância em cada detalhe'),
  ('whatsapp','923330746'),
  ('currency','Kz'),
  ('free_shipping_from','50000'),
  ('delivery_fee','2500'),
  ('payment_methods','Multicaixa Express, Transferência bancária, Pagamento na entrega'),
  ('pay_express_number',''),
  ('pay_bank_name',''),
  ('pay_bank_iban',''),
  ('pay_bank_holder',''),
  ('pay_note','Depois de enviares o pedido, manda o comprovativo no WhatsApp para confirmarmos.'),
  ('hero_title','Elegância em cada detalhe'),
  ('hero_subtitle','Vestidos, ténis, bolsas, sandálias e perfumes escolhidos a dedo para ti.'),
  ('about_text','A Vevala Style nasceu para vestir quem gosta de se sentir bem. Escolhemos cada peça a dedo — vestidos, ténis, bolsas, sandálias e perfumes — para que chegues a qualquer lugar com elegância em cada detalhe.'),
  ('promo_title','Ofertas da semana'),
  ('promo_end',''),
  ('instagram',''),
  ('facebook',''),
  ('tiktok',''),
  ('youtube',''),
  ('address','Waku Kungo, Kuanza Sul'),
  ('announcement','Encomenda pelo WhatsApp e recebe em casa')
on conflict (key) do nothing;

-- formas iniciais (só entram se a tabela estiver vazia; copiam os dados que já tinhas)
insert into payment_methods(name, kind, account, bank, holder, position)
select v.name, v.kind, nullif(v.account,''), nullif(v.bank,''), nullif(v.holder,''), v.pos from (values
  ('Multicaixa Express','wallet',coalesce((select value from settings where key='pay_express_number'),''),'',coalesce((select value from settings where key='pay_bank_holder'),''),1),
  ('Transferência bancária','bank',coalesce((select value from settings where key='pay_bank_iban'),''),coalesce((select value from settings where key='pay_bank_name'),''),coalesce((select value from settings where key='pay_bank_holder'),''),2),
  ('Pagamento na entrega','cod','','','',3)
) as v(name,kind,account,bank,holder,pos)
where not exists (select 1 from payment_methods);

-- localização antiga -> nova (só se ainda for a morada de origem)
update settings set value = 'Waku Kungo, Kuanza Sul' where key = 'address' and value in ('Luanda, Angola','');

-- ============================================================
-- SEGURANÇA (RLS)
-- Público: lê catálogo e cria pedidos. Admin (autenticado): tudo.
-- ============================================================
alter table categories   enable row level security;
alter table products     enable row level security;
alter table banners      enable row level security;
alter table customers    enable row level security;
alter table coupons      enable row level security;
alter table orders       enable row level security;
alter table settings     enable row level security;
alter table testimonials enable row level security;
alter table leads        enable row level security;
alter table delivery_zones enable row level security;
alter table payment_methods enable row level security;

do $$
declare t text;
begin
  foreach t in array array['categories','products','banners','customers','coupons','orders','settings','testimonials','leads','delivery_zones','payment_methods'] loop
    execute format('drop policy if exists "admin_all_%1$s" on %1$s', t);
    execute format('create policy "admin_all_%1$s" on %1$s for all to authenticated using (true) with check (true)', t);
  end loop;
end $$;

-- leitura pública do catálogo
drop policy if exists "public_read_categories" on categories;
create policy "public_read_categories" on categories for select to anon using (active = true);
drop policy if exists "public_read_products" on products;
create policy "public_read_products" on products for select to anon using (active = true);
drop policy if exists "public_read_banners" on banners;
create policy "public_read_banners" on banners for select to anon using (active = true);
drop policy if exists "public_read_settings" on settings;
create policy "public_read_settings" on settings for select to anon using (true);
drop policy if exists "public_read_zones" on delivery_zones;
create policy "public_read_zones" on delivery_zones for select to anon using (active = true);
drop policy if exists "public_read_payments" on payment_methods;
create policy "public_read_payments" on payment_methods for select to anon using (active = true);
drop policy if exists "public_read_testimonials" on testimonials;
create policy "public_read_testimonials" on testimonials for select to anon using (active = true);

-- cupões: NÃO ficam públicos (ninguém consegue listar os códigos).
-- A loja valida um código de cada vez através desta função.
drop policy if exists "public_read_coupons" on coupons;
create or replace function check_coupon(p_code text)
returns setof coupons
language sql security definer stable
set search_path = public
as $$
  select * from coupons where upper(code) = upper(trim(p_code)) and active = true limit 1;
$$;
grant execute on function check_coupon(text) to anon, authenticated;

-- acompanhar pedido: só devolve o estado se o código E o telefone coincidirem
create or replace function track_order(p_code text, p_phone text)
returns table(code text, status text, total numeric, created_at timestamptz, items jsonb, payment_method text, zone text)
language sql security definer stable
set search_path = public
as $$
  select o.code, o.status, o.total, o.created_at, o.items, o.payment_method, o.zone
  from orders o
  where upper(o.code) = upper(trim(p_code))
    and length(regexp_replace(coalesce(p_phone,''), '\D', '', 'g')) >= 9
    and right(regexp_replace(coalesce(o.customer_phone,''), '\D', '', 'g'), 9) = right(regexp_replace(p_phone, '\D', '', 'g'), 9)
  limit 1;
$$;
grant execute on function track_order(text, text) to anon, authenticated;

-- clientes finais podem criar pedido, registar-se e entrar na lista VIP
drop policy if exists "public_insert_orders" on orders;
create policy "public_insert_orders" on orders for insert to anon with check (true);
drop policy if exists "public_insert_customers" on customers;
create policy "public_insert_customers" on customers for insert to anon with check (true);
drop policy if exists "public_insert_leads" on leads;
create policy "public_insert_leads" on leads for insert to anon with check (true);

-- ============================================================
-- STORAGE (imagens e vídeos) — bucket público "vevala"
-- ============================================================
insert into storage.buckets (id, name, public)
values ('vevala','vevala', true)
on conflict (id) do update set public = true;

drop policy if exists "vevala_public_read" on storage.objects;
create policy "vevala_public_read" on storage.objects for select to public using (bucket_id = 'vevala');
drop policy if exists "vevala_admin_insert" on storage.objects;
create policy "vevala_admin_insert" on storage.objects for insert to authenticated with check (bucket_id = 'vevala');
drop policy if exists "vevala_admin_update" on storage.objects;
create policy "vevala_admin_update" on storage.objects for update to authenticated using (bucket_id = 'vevala');
drop policy if exists "vevala_admin_delete" on storage.objects;
create policy "vevala_admin_delete" on storage.objects for delete to authenticated using (bucket_id = 'vevala');

-- ============================================================
-- PRÓXIMOS PASSOS (no painel do Supabase):
-- 1. Authentication > Users > Add user  → cria o teu email/senha de admin
-- 2. Authentication > Providers > Email → desliga "Allow new users to sign up"
--    (assim só tu entras no admin.html)
-- ============================================================
