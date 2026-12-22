-- AgendaCar: perfis, empresas e vínculos
create schema agendacar_private;
revoke all on schema agendacar_private from public, anon, authenticated;
grant usage on schema agendacar_private to authenticated;

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null check (btrim(full_name) <> ''),
  phone text,
  avatar_url text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.tenants (
  id uuid primary key default gen_random_uuid(),
  name text not null check (btrim(name) <> ''),
  slug text not null unique check (
    char_length(slug) between 3 and 63 and slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'
    and slug not in ('admin','api','login','cadastro','painel','auth','public')
  ),
  description text,
  document text,
  email text,
  phone text,
  whatsapp text,
  instagram text,
  logo_url text,
  banner_url text,
  primary_color text not null default '#B9FF36' check (primary_color ~ '^#[0-9A-Fa-f]{6}$'),
  zip_code text,
  street text,
  number text,
  complement text,
  neighborhood text,
  city text,
  state text,
  timezone text not null default 'America/Sao_Paulo',
  max_capacity integer not null default 1 check (max_capacity > 0),
  is_active boolean not null default true,
  is_published boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.tenant_members (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete restrict,
  role text not null check (role in ('owner','manager','employee')),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (tenant_id, user_id)
);
create index tenant_members_by_user on public.tenant_members(user_id, tenant_id);

alter table public.profiles enable row level security;
alter table public.tenants enable row level security;
alter table public.tenant_members enable row level security;

revoke all on public.profiles, public.tenants, public.tenant_members from public, anon, authenticated;
grant select on public.profiles, public.tenant_members to authenticated;
grant insert (id, full_name, phone, avatar_url), update (full_name, phone, avatar_url)
  on public.profiles to authenticated;
-- O documento fica restrito ao servidor.
grant select (id, name, slug, description, email, phone, whatsapp, instagram, logo_url,
  banner_url, primary_color, zip_code, street, number, complement, neighborhood,
  city, state, timezone, max_capacity, is_active, is_published, created_at, updated_at)
  on public.tenants to authenticated;
grant update (name, slug, description, email, phone, whatsapp, instagram, logo_url,
  banner_url, primary_color, zip_code, street, number, complement, neighborhood,
  city, state, timezone, max_capacity, is_published) on public.tenants to authenticated;

create policy profile_read on public.profiles for select to authenticated
  using (id = (select auth.uid()));
create policy profile_create on public.profiles for insert to authenticated
  with check (id = (select auth.uid()));
create policy profile_edit on public.profiles for update to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));
create policy membership_read on public.tenant_members for select to authenticated
  using (user_id = (select auth.uid()) and is_active);
create policy tenant_read on public.tenants for select to authenticated
  using (is_active and id in (select tenant_id from public.tenant_members
    where user_id = (select auth.uid()) and is_active));
create policy tenant_edit on public.tenants for update to authenticated
  using (is_active and id in (select tenant_id from public.tenant_members
    where user_id = (select auth.uid()) and is_active and role = 'owner'))
  with check (is_active and id in (select tenant_id from public.tenant_members
    where user_id = (select auth.uid()) and is_active and role = 'owner'));

create function agendacar_private.touch_updated_at() returns trigger
language plpgsql set search_path = '' as $$
begin
  new.updated_at := now();
  return new;
end;
$$;
revoke all on function agendacar_private.touch_updated_at() from public, anon, authenticated;
create trigger profile_updated before update on public.profiles
  for each row execute function agendacar_private.touch_updated_at();
create trigger tenant_updated before update on public.tenants
  for each row execute function agendacar_private.touch_updated_at();

-- O perfil deve existir. Empresa e vínculo são gravados na mesma transação.
create function agendacar_private.create_tenant(p_name text, p_slug text, p_capacity integer)
returns uuid language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := auth.uid();
  company uuid;
begin
  if actor is null or coalesce((auth.jwt()->>'is_anonymous')::boolean, false) then
    raise exception 'Conta necessária' using errcode = '42501';
  end if;
  insert into public.tenants(name, slug, max_capacity)
    values (btrim(p_name), lower(btrim(p_slug)), p_capacity) returning id into company;
  insert into public.tenant_members(tenant_id, user_id, role) values (company, actor, 'owner');
  return company;
end;
$$;
create function public.create_tenant(p_name text, p_slug text, p_capacity integer default 1)
returns uuid language sql security invoker set search_path = '' as $$
  select agendacar_private.create_tenant(p_name, p_slug, p_capacity);
$$;
revoke all on function agendacar_private.create_tenant(text,text,integer),
  public.create_tenant(text,text,integer) from public, anon, authenticated;
grant execute on function agendacar_private.create_tenant(text,text,integer),
  public.create_tenant(text,text,integer) to authenticated;
