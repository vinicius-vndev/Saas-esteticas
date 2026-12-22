-- AgendaCar: cadastro interno por estética. Telefones podem ser compartilhados.
create table public.customers (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  full_name text not null check (full_name ~ '[^[:space:]]'),
  phone text not null check (phone ~ '[0-9]'),
  email text,
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (tenant_id, id)
);
create index customers_phone on public.customers(tenant_id, phone);
create trigger customer_updated before update on public.customers
  for each row execute function agendacar_private.touch_updated_at();

create table public.vehicles (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  customer_id uuid not null,
  brand text not null check (brand ~ '[^[:space:]]'),
  model text not null check (model ~ '[^[:space:]]'),
  year integer check (year between 1886 and 9999),
  color text,
  plate text,
  category text,
  notes text,
  created_at timestamptz not null default now(),
  foreign key (tenant_id, customer_id) references public.customers(tenant_id, id)
    on delete no action,
  -- Permite que a futura agenda valide empresa, cliente e veículo juntos.
  unique (tenant_id, customer_id, id)
);

alter table public.customers enable row level security;
revoke all on public.customers from public, anon, authenticated;
grant select, insert (tenant_id, full_name, phone, email, notes),
  update (full_name, phone, email, notes), delete on public.customers to authenticated;

-- A política tenant_read limita a consulta a empresas e vínculos ativos.
create policy customers_read on public.customers for select to authenticated
  using (tenant_id in (select id from public.tenants));
create policy customers_insert on public.customers for insert to authenticated
  with check (tenant_id in (
    select m.tenant_id from public.tenant_members m
    join public.tenants t on t.id = m.tenant_id
    where m.user_id = (select auth.uid()) and m.is_active and t.is_active
      and m.role in ('owner','manager')
  ));
create policy customers_update on public.customers for update to authenticated
  using (tenant_id in (
    select m.tenant_id from public.tenant_members m
    join public.tenants t on t.id = m.tenant_id
    where m.user_id = (select auth.uid()) and m.is_active and t.is_active
      and m.role in ('owner','manager')
  ))
  with check (tenant_id in (
    select m.tenant_id from public.tenant_members m
    join public.tenants t on t.id = m.tenant_id
    where m.user_id = (select auth.uid()) and m.is_active and t.is_active
      and m.role in ('owner','manager')
  ));
create policy customers_delete on public.customers for delete to authenticated
  using (tenant_id in (
    select m.tenant_id from public.tenant_members m
    join public.tenants t on t.id = m.tenant_id
    where m.user_id = (select auth.uid()) and m.is_active and t.is_active
      and m.role = 'owner'
  ));

alter table public.vehicles enable row level security;
revoke all on public.vehicles from public, anon, authenticated;
grant select, insert (tenant_id, customer_id, brand, model, year, color, plate, category, notes),
  update (brand, model, year, color, plate, category, notes), delete on public.vehicles to authenticated;

-- A política tenant_read limita a consulta a empresas e vínculos ativos.
create policy vehicles_read on public.vehicles for select to authenticated
  using (tenant_id in (select id from public.tenants));
create policy vehicles_insert on public.vehicles for insert to authenticated
  with check (tenant_id in (
    select m.tenant_id from public.tenant_members m
    join public.tenants t on t.id = m.tenant_id
    where m.user_id = (select auth.uid()) and m.is_active and t.is_active
      and m.role in ('owner','manager')
  ));
create policy vehicles_update on public.vehicles for update to authenticated
  using (tenant_id in (
    select m.tenant_id from public.tenant_members m
    join public.tenants t on t.id = m.tenant_id
    where m.user_id = (select auth.uid()) and m.is_active and t.is_active
      and m.role in ('owner','manager')
  ))
  with check (tenant_id in (
    select m.tenant_id from public.tenant_members m
    join public.tenants t on t.id = m.tenant_id
    where m.user_id = (select auth.uid()) and m.is_active and t.is_active
      and m.role in ('owner','manager')
  ));
create policy vehicles_delete on public.vehicles for delete to authenticated
  using (tenant_id in (
    select m.tenant_id from public.tenant_members m
    join public.tenants t on t.id = m.tenant_id
    where m.user_id = (select auth.uid()) and m.is_active and t.is_active
      and m.role = 'owner'
  ));
