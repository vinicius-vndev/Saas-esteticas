-- Recebimentos manuais das estéticas. Não movimenta dinheiro nem paga assinaturas.
create table public.payments (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null,
  appointment_id uuid not null,
  amount numeric(12,2) not null check (amount > 0 and amount <> 'NaN'::numeric),
  payment_method text not null check (payment_method in
    ('pix','cash','credit_card','debit_card','bank_transfer')),
  status text not null default 'paid' check (status in ('paid','voided')),
  paid_at timestamptz not null default now(),
  notes text,
  created_at timestamptz not null default now(),
  recorded_by uuid not null,
  voided_at timestamptz,
  voided_by uuid,
  void_reason text,
  foreign key (tenant_id,appointment_id) references public.appointments(tenant_id,id),
  foreign key (tenant_id,recorded_by) references public.tenant_members(tenant_id,user_id),
  foreign key (tenant_id,voided_by) references public.tenant_members(tenant_id,user_id),
  check ((status='paid' and voided_at is null and voided_by is null and void_reason is null)
    or (status='voided' and voided_at is not null and voided_by is not null
        and void_reason is not null and void_reason ~ '[^[:space:]]'))
);
create index payments_booking on public.payments(tenant_id,appointment_id);
create index payments_receipts on public.payments(tenant_id,paid_at) where status='paid';
create index payments_author on public.payments(tenant_id,recorded_by);
create index payments_void_author on public.payments(tenant_id,voided_by);

alter table public.payments enable row level security;
revoke all on public.payments from public,anon,authenticated;
grant select on public.payments to authenticated;
create policy payments_read on public.payments for select to authenticated
 using (tenant_id in (
   select m.tenant_id from public.tenant_members m join public.tenants t on t.id=m.tenant_id
   where m.user_id=(select auth.uid()) and m.is_active and t.is_active and m.role in ('owner','manager')
 ));

-- Usa o mesmo bloqueio da agenda para evitar conflito com cancelamentos e pagamentos simultâneos.
create function agendacar_private.record_payment(p_tenant uuid,p_booking uuid,p_amount numeric,
 p_method text,p_notes text,p_request_id uuid)
returns uuid language plpgsql security definer set search_path='' as $$
declare
  due numeric;
  receipt uuid:=coalesce(p_request_id,gen_random_uuid());
  previous public.payments;
begin
  perform agendacar_private.lock_calendar(p_tenant);
  if p_amount is null or p_amount<=0 or p_amount>=1e10 or p_amount<>round(p_amount,2) then
    raise exception 'Valor inválido' using errcode='22023';
  end if;
  select * into previous from public.payments where tenant_id=p_tenant and id=receipt;
  if found then
    if previous.appointment_id=p_booking and previous.amount=p_amount and previous.payment_method=p_method
       and previous.recorded_by=auth.uid() and previous.notes is not distinct from p_notes then
      return receipt;
    end if;
    raise exception 'Identificador de lançamento já utilizado' using errcode='22023';
  end if;
  select total_price into due from public.appointments where tenant_id=p_tenant and id=p_booking
    and status in ('confirmed','in_progress','completed') for update;
  if not found then raise exception 'Agendamento inválido para recebimento' using errcode='22023'; end if;
  select due-coalesce(sum(amount),0) into due from public.payments
    where tenant_id=p_tenant and appointment_id=p_booking and status='paid';
  if p_amount>due then raise exception 'Valor acima do saldo' using errcode='22023'; end if;
  insert into public.payments(id,tenant_id,appointment_id,amount,payment_method,notes,recorded_by)
    values(receipt,p_tenant,p_booking,p_amount,p_method,p_notes,auth.uid());
  return receipt;
end;
$$;

create function agendacar_private.void_payment(p_tenant uuid,p_payment uuid,p_reason text)
returns void language plpgsql security definer set search_path='' as $$
begin
  perform agendacar_private.lock_calendar(p_tenant);
  if not exists(select from public.tenant_members where tenant_id=p_tenant and user_id=auth.uid()
    and is_active and role='owner') then raise exception 'Acesso negado' using errcode='42501'; end if;
  update public.payments set status='voided',void_reason=btrim(p_reason),voided_at=clock_timestamp(),
    voided_by=auth.uid() where tenant_id=p_tenant and id=p_payment and status='paid';
  if not found then raise exception 'Pagamento inválido ou já anulado' using errcode='22023'; end if;
end;
$$;

create function public.record_payment(p_tenant uuid,p_booking uuid,p_amount numeric,
 p_method text,p_notes text default null,p_request_id uuid default null)
returns uuid language sql security invoker set search_path='' as $$
 select agendacar_private.record_payment(p_tenant,p_booking,p_amount,p_method,p_notes,p_request_id);
$$;
create function public.void_payment(p_tenant uuid,p_payment uuid,p_reason text)
returns void language sql security invoker set search_path='' as $$
 select agendacar_private.void_payment(p_tenant,p_payment,p_reason);
$$;
revoke all on function public.record_payment(uuid,uuid,numeric,text,text,uuid),
 agendacar_private.record_payment(uuid,uuid,numeric,text,text,uuid),
 public.void_payment(uuid,uuid,text), agendacar_private.void_payment(uuid,uuid,text)
 from public,anon,authenticated;
grant execute on function public.record_payment(uuid,uuid,numeric,text,text,uuid),
 agendacar_private.record_payment(uuid,uuid,numeric,text,text,uuid),
 public.void_payment(uuid,uuid,text), agendacar_private.void_payment(uuid,uuid,text)
 to authenticated;

-- Cancelar o atendimento não anula o dinheiro já registrado.
create view public.payment_summary with (security_invoker=true) as
 select a.tenant_id,a.id as appointment_id,a.status as appointment_status,a.total_price,
   coalesce(p.paid,0) as total_paid,
   case when a.status in ('confirmed','in_progress','completed')
     then a.total_price-coalesce(p.paid,0) else 0 end as balance_due,
   (a.status in ('cancelled','no_show') and coalesce(p.paid,0)>0) as needs_review
 from public.appointments a
 join public.tenant_members m on m.tenant_id=a.tenant_id and m.user_id=(select auth.uid())
   and m.is_active and m.role in ('owner','manager')
 left join (
   select tenant_id,appointment_id,sum(amount) as paid from public.payments
    where status='paid' group by tenant_id,appointment_id
 ) p on p.tenant_id=a.tenant_id and p.appointment_id=a.id;
revoke all on public.payment_summary from public,anon,authenticated;
grant select on public.payment_summary to authenticated;
