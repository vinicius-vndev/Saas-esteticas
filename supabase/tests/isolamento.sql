begin;
select set_config('test.a',gen_random_uuid()::text,true),
       set_config('test.b',gen_random_uuid()::text,true);
insert into auth.users(id) values (current_setting('test.a')::uuid),(current_setting('test.b')::uuid);
set local role authenticated;
select set_config('request.jwt.claims', json_build_object('sub',current_setting('test.a'))::text,true);
insert into public.profiles(id,full_name) values(auth.uid(),'Teste A');
select set_config('test.company',public.create_tenant('Teste A','teste-'||auth.uid(),2)::text,true);
update public.tenants set max_capacity=3 where id=current_setting('test.company')::uuid;
do $$
begin
  if (select max_capacity from public.tenants where id=current_setting('test.company')::uuid) is distinct from 3 then raise exception 'Edição pelo proprietário'; end if;
  begin
    perform public.create_tenant('Teste','teste-'||auth.uid(),1);
    raise exception 'Slug duplicado';
  exception when unique_violation then null; end;
  begin
    update public.tenants set max_capacity=0;
    raise exception 'Capacidade inválida';
  exception when check_violation then null; end;
end $$;
select set_config('request.jwt.claims', json_build_object('sub',current_setting('test.b'))::text,true);
insert into public.profiles(id,full_name) values(auth.uid(),'Teste B');
select public.create_tenant('Teste B','teste-'||auth.uid());
do $$
begin
  if (select count(id) from public.tenants) <> 1 or
     exists(select 1 from public.tenants where id=current_setting('test.company')::uuid) or
     (select count(*) from public.profiles) <> 1 or
     (select count(*) from public.tenant_members) <> 1 then raise exception 'Falha de isolamento'; end if;
  update public.tenants set name='Inválido' where id=current_setting('test.company')::uuid;
  if found then raise exception 'Alteração de outra empresa'; end if;
  begin
    insert into public.tenant_members(tenant_id,user_id,role) values(current_setting('test.company')::uuid,auth.uid(),'owner');
    raise exception 'Vínculo indevido';
  exception when insufficient_privilege then null; end;
end $$;
reset role;
insert into public.tenant_members(tenant_id,user_id,role) values(current_setting('test.company')::uuid,current_setting('test.b')::uuid,'employee');
set local role authenticated;
do $$
begin
  if (select count(id) from public.tenants) <> 2 then raise exception 'Acesso multiempresa'; end if;
  update public.tenants set max_capacity=5 where id=current_setting('test.company')::uuid;
  if found then raise exception 'Edição por funcionário'; end if;
  begin
    update public.tenant_members set role='owner';
    raise exception 'Promoção indevida';
  exception when insufficient_privilege then null; end;
end $$;
set local role anon;
do $$
begin
  begin
    perform id from public.tenants;
    raise exception 'Leitura anônima';
  exception when insufficient_privilege then null; end;
end $$;
reset role;
select 'OK' as isolamento;
rollback;
