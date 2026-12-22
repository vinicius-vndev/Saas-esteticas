-- AgendaCar: cada reserva ocupa [início, fim).
create table public.appointments (
 id uuid primary key default gen_random_uuid(),
 tenant_id uuid not null references public.tenants,
 customer_id uuid not null,
 vehicle_id uuid not null,
 start_at timestamptz not null,
 end_at timestamptz not null,
 total_price numeric(12,2) not null check(total_price>=0 and total_price<>'NaN'::numeric),
 status text not null default 'pending' check(status in
   ('pending','confirmed','in_progress','completed','cancelled','rejected','no_show')),
 customer_notes text,
 internal_notes text,
 rejection_reason text,
 approved_by uuid,
 approved_at timestamptz,
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now(),
 unique(tenant_id,id),
 foreign key(tenant_id,customer_id,vehicle_id) references public.vehicles(tenant_id,customer_id,id),
 foreign key(tenant_id,approved_by) references public.tenant_members(tenant_id,user_id),
 check(isfinite(start_at) and isfinite(end_at) and end_at>start_at),
 check((approved_by is null)=(approved_at is null)),
 check(status not in ('confirmed','in_progress','completed','no_show') or approved_by is not null)
);
create index appointments_calendar on public.appointments(tenant_id,start_at,end_at);
create index appointments_vehicle on public.appointments(tenant_id,customer_id,vehicle_id);
create index appointments_approver on public.appointments(tenant_id,approved_by);
create trigger appointment_updated before update on public.appointments
 for each row execute function agendacar_private.touch_updated_at();

create table public.appointment_services (
 id uuid primary key default gen_random_uuid(),
 tenant_id uuid not null,
 appointment_id uuid not null,
 service_id uuid not null,
 service_name text not null,
 price numeric(10,2) not null check(price>=0 and price<>'NaN'::numeric),
 duration_minutes integer not null check(duration_minutes>0),
 unique(tenant_id,appointment_id,service_id),
 foreign key(tenant_id,appointment_id) references public.appointments(tenant_id,id),
 foreign key(tenant_id,service_id) references public.services(tenant_id,id)
);
create index appointment_services_catalog on public.appointment_services(tenant_id,service_id);

alter table public.appointments enable row level security;
alter table public.appointment_services enable row level security;
revoke all on public.appointments,public.appointment_services from public,anon,authenticated;
grant select on public.appointments,public.appointment_services to authenticated;
create policy appointments_team on public.appointments for select to authenticated
 using (tenant_id in (select id from public.tenants));
create policy items_team on public.appointment_services for select to authenticated
 using (tenant_id in (select id from public.tenants));

-- Serializa gravações por empresa. A consulta de vagas usa o estado após a espera.
create function agendacar_private.lock_calendar(company uuid)
returns void language plpgsql set search_path='' as $$
begin
 if current_setting('transaction_isolation') <> 'read committed' then
   raise exception 'Use READ COMMITTED para alterar a agenda';
 end if;
 perform 1 from public.tenants t join public.tenant_members m on m.tenant_id=t.id
 where t.id=company and t.is_active and m.user_id=auth.uid() and m.is_active
   and m.role in ('owner','manager') for no key update of t for share of m;
 if not found then raise exception 'Acesso negado' using errcode='42501'; end if;
end;
$$;

create function agendacar_private.slot_free(company uuid, starts timestamptz,
 ends timestamptz, car uuid, skip_id uuid)
returns boolean language plpgsql stable set search_path='' as $$
declare
 tz text;
 capacity integer;
 d date;
begin
 select timezone,max_capacity into tz,capacity from public.tenants where id=company and is_active;
 if not found or starts is null or ends is null or not isfinite(starts) or not isfinite(ends)
    or ends<=starts or starts<statement_timestamp() then return false; end if;
 d := (starts at time zone tz)::date;
 if not exists (
   select from public.business_hours h where tenant_id=company and not is_closed
   and day_of_week=extract(dow from d)
   and starts>=((d+h.open_time) at time zone tz)
   and ends<=((d+h.close_time) at time zone tz)
   and (h.break_start is null or ends<=((d+h.break_start) at time zone tz)
     or starts>=((d+h.break_end) at time zone tz))
 ) or exists (
   select from public.blocked_times where tenant_id=company and start_at<ends and end_at>starts
 ) then return false; end if;
 -- Agrupa saídas e entradas no mesmo instante antes de calcular o pico.
 return (
   with busy as (
     select start_at,end_at,vehicle_id from public.appointments
     where tenant_id=company and id is distinct from skip_id and start_at<ends and end_at>starts
       and status in ('pending','confirmed','in_progress')
   ), events as (
     select greatest(starts,start_at) moment,1 delta from busy
     union all select end_at,-1 from busy
   ), occupancy as (
     select sum(sum(delta)) over(order by moment) used from events group by moment
   )
   select not exists(select from occupancy where used>=capacity)
     and not exists(select from busy where vehicle_id=car)
 );
end;
$$;

revoke all on function agendacar_private.lock_calendar(uuid),
 agendacar_private.slot_free(uuid,timestamptz,timestamptz,uuid,uuid)
 from public,anon,authenticated;

create function agendacar_private.check_slot(p_tenant uuid,p_start timestamptz,p_services uuid[],p_vehicle uuid default null)
returns boolean language plpgsql security definer set search_path='' as $$
declare mins bigint;
begin
 if not exists(select from public.tenant_members where tenant_id=p_tenant
    and user_id=auth.uid() and is_active) then return false; end if;
 select sum(duration_minutes) into mins from public.services
   where tenant_id=p_tenant and is_active and id=any(p_services)
   having count(*)=cardinality(p_services);
 if mins is null or mins>1500 then return false; end if;
 return agendacar_private.slot_free(p_tenant,p_start,p_start+mins*interval '1 minute',p_vehicle,null);
end;
$$;
create function public.check_slot(p_tenant uuid,p_start timestamptz,p_services uuid[],p_vehicle uuid default null)
returns boolean language sql security invoker set search_path='' as $$
 select agendacar_private.check_slot(p_tenant,p_start,p_services,p_vehicle);
$$;
revoke all on function public.check_slot(uuid,timestamptz,uuid[],uuid), agendacar_private.check_slot(uuid,timestamptz,uuid[],uuid) from public,anon,authenticated;
grant execute on function public.check_slot(uuid,timestamptz,uuid[],uuid), agendacar_private.check_slot(uuid,timestamptz,uuid[],uuid) to authenticated;

create function agendacar_private.request_appointment(p_tenant uuid,p_customer uuid,p_vehicle uuid,p_start timestamptz,p_services uuid[],p_notes text default null)
returns uuid language plpgsql security definer set search_path='' as $$
declare
 booking uuid;
 items public.services[];
 mins bigint;
 total numeric;
 finish timestamptz;
begin
 perform agendacar_private.lock_calendar(p_tenant);
 if not exists(select from public.vehicles where tenant_id=p_tenant and customer_id=p_customer
   and id=p_vehicle) then raise exception 'Veículo ou cliente inválido' using errcode='22023'; end if;
 select array_agg(s),sum(s.duration_minutes),sum(s.price) into items,mins,total
 from public.services s where s.tenant_id=p_tenant and s.is_active and s.id=any(p_services);
 if mins is null or mins>1500 or cardinality(items)<>cardinality(p_services)
   then raise exception 'Lista de serviços inválida' using errcode='22023'; end if;
 finish := p_start+mins*interval '1 minute';
 if not agendacar_private.slot_free(p_tenant,p_start,finish,p_vehicle,null)
   then raise exception 'Horário indisponível' using errcode='P0002'; end if;
 insert into public.appointments(tenant_id,customer_id,vehicle_id,start_at,end_at,total_price,customer_notes)
   values(p_tenant,p_customer,p_vehicle,p_start,finish,total,p_notes) returning id into booking;
 insert into public.appointment_services(tenant_id,appointment_id,service_id,service_name,price,duration_minutes)
   select p_tenant,booking,id,name,price,duration_minutes from unnest(items);
 return booking;
end;
$$;
create function public.request_appointment(p_tenant uuid,p_customer uuid,p_vehicle uuid,p_start timestamptz,p_services uuid[],p_notes text default null)
returns uuid language sql security invoker set search_path='' as $$
 select agendacar_private.request_appointment(p_tenant,p_customer,p_vehicle,p_start,p_services,p_notes);
$$;
revoke all on function public.request_appointment(uuid,uuid,uuid,timestamptz,uuid[],text), agendacar_private.request_appointment(uuid,uuid,uuid,timestamptz,uuid[],text) from public,anon,authenticated;
grant execute on function public.request_appointment(uuid,uuid,uuid,timestamptz,uuid[],text), agendacar_private.request_appointment(uuid,uuid,uuid,timestamptz,uuid[],text) to authenticated;

create function agendacar_private.set_appointment_status(p_tenant uuid,p_booking uuid,p_status text,p_reason text default null)
returns void language plpgsql security definer set search_path='' as $$
declare a public.appointments;
begin
 perform agendacar_private.lock_calendar(p_tenant);
 select * into a from public.appointments where tenant_id=p_tenant and id=p_booking for update;
 if not found or p_status is null or not (
   (a.status='pending' and p_status in ('confirmed','rejected','cancelled')) or
   (a.status='confirmed' and p_status in ('in_progress','cancelled','no_show')) or
   (a.status='in_progress' and p_status in ('completed','cancelled'))
 ) then raise exception 'Mudança de status inválida' using errcode='22023'; end if;
 if p_status='confirmed' and not agendacar_private.slot_free(
   p_tenant,a.start_at,a.end_at,a.vehicle_id,a.id)
   then raise exception 'Horário indisponível' using errcode='P0002'; end if;
 if p_status in ('in_progress','no_show') and statement_timestamp()<a.start_at
   then raise exception 'Atendimento ainda não começou' using errcode='22023'; end if;
 update public.appointments set status=p_status,
   approved_by=case when p_status='confirmed' then auth.uid() else approved_by end,
   approved_at=case when p_status='confirmed' then now() else approved_at end,
   rejection_reason=case when p_status='rejected' then p_reason end
   where id=p_booking and tenant_id=p_tenant;
end;
$$;
create function public.set_appointment_status(p_tenant uuid,p_booking uuid,p_status text,p_reason text default null)
returns void language sql security invoker set search_path='' as $$
 select agendacar_private.set_appointment_status(p_tenant,p_booking,p_status,p_reason);
$$;
revoke all on function public.set_appointment_status(uuid,uuid,text,text), agendacar_private.set_appointment_status(uuid,uuid,text,text) from public,anon,authenticated;
grant execute on function public.set_appointment_status(uuid,uuid,text,text), agendacar_private.set_appointment_status(uuid,uuid,text,text) to authenticated;
