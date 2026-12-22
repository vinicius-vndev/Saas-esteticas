begin;
select set_config('test.a',gen_random_uuid()::text,true),
       set_config('test.b',gen_random_uuid()::text,true);
insert into auth.users(id) values (current_setting('test.a')::uuid),(current_setting('test.b')::uuid);
set local role authenticated;
select set_config('request.jwt.claims', json_build_object('sub',current_setting('test.a'))::text,true);
insert into public.profiles(id,full_name) values(auth.uid(),'Teste A');
select set_config('test.company',public.create_tenant('Teste A','teste-'||auth.uid(),2)::text,true);
do $$
begin
  if not exists (select 1 from public.subscription_summary
    where tenant_id=current_setting('test.company')::uuid and monthly_price=59.90
    and status='trialing' and trial_start=now() and trial_end=now()+interval '336 hours')
    then raise exception 'Teste inicial inválido'; end if;
  begin
    update public.subscriptions set status='expired';
    raise exception 'Proprietário alterou assinatura';
  exception when insufficient_privilege then null; end;
  begin
    perform external_customer_id from public.subscriptions;
    raise exception 'Identificador externo exposto';
  exception when insufficient_privilege then null; end;
end $$;
reset role;
do $$
begin
  begin
    insert into public.subscriptions(tenant_id) values(current_setting('test.company')::uuid);
    raise exception 'Assinatura duplicada';
  exception when unique_violation then null; end;
end $$;
update public.subscriptions set trial_start=now()-interval '336 hours', trial_end=now()
  where tenant_id=current_setting('test.company')::uuid;
set local role authenticated;
do $$
begin
  if (select status from public.subscription_summary) is distinct from 'expired'
    then raise exception 'Vencimento inválido'; end if;
end $$;
select set_config('request.jwt.claims', json_build_object('sub',current_setting('test.b'))::text,true);
insert into public.profiles(id,full_name) values(auth.uid(),'Teste B');
select public.create_tenant('Teste B','teste-'||auth.uid());
reset role;
insert into public.tenant_members(tenant_id,user_id,role)
  values(current_setting('test.company')::uuid,current_setting('test.b')::uuid,'employee');
set local role authenticated;
do $$
begin
  if (select count(*) from public.subscription_summary) <> 1 or
     exists(select id from public.subscriptions where tenant_id=current_setting('test.company')::uuid)
     then raise exception 'Falha no isolamento'; end if;
end $$;
set local role anon;
do $$
begin
  begin
    perform id from public.subscription_summary;
    raise exception 'Acesso anônimo';
  exception when insufficient_privilege then null; end;
end $$;
reset role;
select 'OK' as assinaturas;
rollback;
