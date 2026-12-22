-- AgendaCar: configuração da estética. Domingo = 0, sábado = 6.
create table public.business_hours (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  day_of_week smallint not null check (day_of_week between 0 and 6),
  open_time time,
  close_time time,
  break_start time,
  break_end time,
  is_closed boolean not null default true,
  unique (tenant_id, day_of_week),
  constraint valid_business_hours check (
    (is_closed and open_time is null and close_time is null and break_start is null and break_end is null)
    or (not is_closed and open_time is not null and close_time is not null
      and open_time < close_time and (
        (break_start is null and break_end is null)
        or (break_start is not null and break_end is not null
          and open_time < break_start and break_start < break_end and break_end < close_time)
      ))
  )
);

create table public.blocked_times (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  start_at timestamptz not null,
  end_at timestamptz not null,
  reason text,
  created_by uuid not null default auth.uid(),
  created_at timestamptz not null default now(),
  check (start_at < end_at),
  foreign key (tenant_id, created_by) references public.tenant_members(tenant_id, user_id)
);
create index blocked_times_calendar on public.blocked_times(tenant_id, start_at, end_at);
create index blocked_times_author on public.blocked_times(tenant_id, created_by);

create table public.services (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  name text not null check (btrim(name) <> ''),
  description text,
  price numeric(10,2) not null check (price >= 0 and price <> 'NaN'::numeric),
  duration_minutes integer not null check (duration_minutes > 0),
  image_url text,
  is_active boolean not null default true,
  display_order integer not null default 0 check (display_order >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (tenant_id, id)
);
create index services_catalog on public.services(tenant_id, display_order);
create trigger service_updated before update on public.services
  for each row execute function agendacar_private.touch_updated_at();

create table public.gallery (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  image_url text not null check (btrim(image_url) <> ''),
  title text,
  description text,
  display_order integer not null default 0 check (display_order >= 0),
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);
create index gallery_catalog on public.gallery(tenant_id, display_order);

-- Cada empresa começa sem horários disponíveis.
create function agendacar_private.init_hours() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.business_hours(tenant_id, day_of_week)
    select new.id, d from generate_series(0,6) d;
  return new;
end;
$$;
revoke all on function agendacar_private.init_hours() from public, anon, authenticated;
create trigger init_tenant_hours after insert on public.tenants
  for each row execute function agendacar_private.init_hours();
insert into public.business_hours(tenant_id, day_of_week)
  select t.id, d from public.tenants t cross join generate_series(0,6) d;

-- A consulta pública não dá acesso direto ao cadastro da empresa.
create function agendacar_private.published_tenants() returns setof uuid
language sql stable security definer set search_path = '' as $$
  select id from public.tenants where is_active and is_published;
$$;
revoke all on function agendacar_private.published_tenants() from public;
grant execute on function agendacar_private.published_tenants() to anon, authenticated;

alter table public.business_hours enable row level security;
revoke all on public.business_hours from public, anon, authenticated;
grant select, update (open_time, close_time, break_start, break_end, is_closed) on public.business_hours to authenticated;
grant select on public.business_hours to anon;
create policy business_hours_public on public.business_hours for select to anon
  using (tenant_id in (select agendacar_private.published_tenants()));
create policy business_hours_read on public.business_hours for select to authenticated
  using (tenant_id in (select id from public.tenants) or (tenant_id in (select agendacar_private.published_tenants())));
create policy business_hours_edit on public.business_hours for update to authenticated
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

alter table public.blocked_times enable row level security;
revoke all on public.blocked_times from public, anon, authenticated;
grant select, update (start_at, end_at, reason) on public.blocked_times to authenticated;
grant insert (tenant_id, start_at, end_at, reason), delete on public.blocked_times to authenticated;
create policy blocked_times_read on public.blocked_times for select to authenticated
  using (tenant_id in (select id from public.tenants));
create policy blocked_times_edit on public.blocked_times for update to authenticated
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
create policy blocked_times_create on public.blocked_times for insert to authenticated
  with check (created_by = (select auth.uid()) and tenant_id in (
    select m.tenant_id from public.tenant_members m
    join public.tenants t on t.id = m.tenant_id
    where m.user_id = (select auth.uid()) and m.is_active and t.is_active
      and m.role in ('owner','manager')
  ));
create policy blocked_times_remove on public.blocked_times for delete to authenticated
  using (tenant_id in (
    select m.tenant_id from public.tenant_members m
    join public.tenants t on t.id = m.tenant_id
    where m.user_id = (select auth.uid()) and m.is_active and t.is_active
      and m.role in ('owner','manager')
  ));

alter table public.services enable row level security;
revoke all on public.services from public, anon, authenticated;
grant select, update (name, description, price, duration_minutes, image_url, is_active, display_order) on public.services to authenticated;
grant insert (tenant_id, name, description, price, duration_minutes, image_url, is_active, display_order), delete on public.services to authenticated;
grant select on public.services to anon;
create policy services_public on public.services for select to anon
  using (is_active and tenant_id in (select agendacar_private.published_tenants()));
create policy services_read on public.services for select to authenticated
  using (tenant_id in (select id from public.tenants) or (is_active and tenant_id in (select agendacar_private.published_tenants())));
create policy services_edit on public.services for update to authenticated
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
create policy services_create on public.services for insert to authenticated
  with check (tenant_id in (
    select m.tenant_id from public.tenant_members m
    join public.tenants t on t.id = m.tenant_id
    where m.user_id = (select auth.uid()) and m.is_active and t.is_active
      and m.role in ('owner','manager')
  ));
create policy services_remove on public.services for delete to authenticated
  using (tenant_id in (
    select m.tenant_id from public.tenant_members m
    join public.tenants t on t.id = m.tenant_id
    where m.user_id = (select auth.uid()) and m.is_active and t.is_active
      and m.role in ('owner','manager')
  ));

alter table public.gallery enable row level security;
revoke all on public.gallery from public, anon, authenticated;
grant select, update (image_url, title, description, display_order, is_active) on public.gallery to authenticated;
grant insert (tenant_id, image_url, title, description, display_order, is_active), delete on public.gallery to authenticated;
grant select on public.gallery to anon;
create policy gallery_public on public.gallery for select to anon
  using (is_active and tenant_id in (select agendacar_private.published_tenants()));
create policy gallery_read on public.gallery for select to authenticated
  using (tenant_id in (select id from public.tenants) or (is_active and tenant_id in (select agendacar_private.published_tenants())));
create policy gallery_edit on public.gallery for update to authenticated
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
create policy gallery_create on public.gallery for insert to authenticated
  with check (tenant_id in (
    select m.tenant_id from public.tenant_members m
    join public.tenants t on t.id = m.tenant_id
    where m.user_id = (select auth.uid()) and m.is_active and t.is_active
      and m.role in ('owner','manager')
  ));
create policy gallery_remove on public.gallery for delete to authenticated
  using (tenant_id in (
    select m.tenant_id from public.tenant_members m
    join public.tenants t on t.id = m.tenant_id
    where m.user_id = (select auth.uid()) and m.is_active and t.is_active
      and m.role in ('owner','manager')
  ));
