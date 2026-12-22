-- Uma assinatura por estética. Nenhuma cobrança é iniciada por esta migração.
create table public.subscriptions (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null unique references public.tenants(id) on delete restrict,
  plan_name text not null default 'AgendaCar',
  monthly_price numeric(10,2) not null default 59.90 check (monthly_price = 59.90),
  status text not null default 'trialing'
    check (status in ('trialing','active','past_due','cancelled','expired')),
  trial_start timestamptz not null default now(),
  trial_end timestamptz not null default (now() + interval '336 hours'),
  current_period_start timestamptz,
  current_period_end timestamptz,
  provider text,
  external_customer_id text,
  external_subscription_id text,
  cancelled_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (trial_end - trial_start = interval '336 hours'),
  check ((current_period_start is null) = (current_period_end is null)),
  check (current_period_end > current_period_start),
  check (status <> 'active' or current_period_end is not null),
  check (status <> 'cancelled' or cancelled_at is not null),
  check (external_subscription_id is null or provider is not null),
  unique (provider, external_subscription_id)
);

alter table public.subscriptions enable row level security;
revoke all on public.subscriptions from public, anon, authenticated;
grant select (id, tenant_id, plan_name, monthly_price, status, trial_start, trial_end,
  current_period_start, current_period_end, cancelled_at, created_at, updated_at)
  on public.subscriptions to authenticated;

create policy owner_reads_subscription on public.subscriptions
  for select to authenticated using (
    tenant_id in (select tenant_id from public.tenant_members
      where user_id = (select auth.uid()) and role = 'owner' and is_active)
  );

create trigger subscription_updated before update on public.subscriptions
  for each row execute function agendacar_private.touch_updated_at();

create function agendacar_private.start_trial() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.subscriptions(tenant_id) values(new.id);
  return new;
end;
$$;
revoke all on function agendacar_private.start_trial() from public, anon, authenticated;
create trigger start_tenant_trial after insert on public.tenants
  for each row execute function agendacar_private.start_trial();

-- Ler por esta visão para refletir o vencimento sem depender de tarefa agendada.
create view public.subscription_summary with (security_invoker = true) as
select id, tenant_id, plan_name, monthly_price,
  case when status = 'trialing' and now() >= trial_end then 'expired'
       else status end as status,
  trial_start, trial_end, current_period_start, current_period_end, cancelled_at
from public.subscriptions;
revoke all on public.subscription_summary from public, anon, authenticated;
grant select on public.subscription_summary to authenticated;
