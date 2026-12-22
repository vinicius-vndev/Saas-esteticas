begin;
select set_config('test.a',gen_random_uuid()::text,true),
       set_config('test.b',gen_random_uuid()::text,true);
insert into auth.users(id) values (current_setting('test.a')::uuid),(current_setting('test.b')::uuid);
set local role authenticated;
select set_config('request.jwt.claims', json_build_object('sub',current_setting('test.a'))::text,true);
insert into public.profiles(id,full_name) values(auth.uid(),'Teste A');
select set_config('test.company',public.create_tenant('Teste A','teste-'||auth.uid(),2)::text,true);
update public.business_hours set open_time='08:00', close_time='18:00', break_start='12:00', break_end='13:00', is_closed=false where day_of_week=1;
insert into public.blocked_times(tenant_id,start_at,end_at,reason)
values(current_setting('test.company')::uuid,now(),now()+interval '1 hour','Teste');
insert into public.services(tenant_id,name,price,duration_minutes,is_active)
select current_setting('test.company')::uuid,'Lavagem',120,90,x from unnest(array[true,false]) x;
insert into public.gallery(tenant_id,image_url,is_active)
select current_setting('test.company')::uuid,'https://example.org/test.jpg',x from unnest(array[true,false]) x;
do $$
begin
  if (select count(*) from public.business_hours where is_closed) <> 6 or
    (select count(*) from public.services) <> 2 or (select count(*) from public.gallery) <> 2 or
    (select created_by from public.blocked_times) is distinct from auth.uid() then raise exception 'Cadastro de configuração'; end if;
  begin
    update public.business_hours set break_end='19:00' where day_of_week=1;
    raise exception 'Intervalo inválido';
  exception when check_violation then null; end;
  begin
    update public.services set price=-1;
    raise exception 'Preço inválido';
  exception when check_violation then null; end;
  begin
    update public.services set duration_minutes=0;
    raise exception 'Duração inválida';
  exception when check_violation then null; end;
  begin
    update public.blocked_times set end_at=start_at;
    raise exception 'Bloqueio inválido';
  exception when check_violation then null; end;
end $$;
select set_config('request.jwt.claims', json_build_object('sub',current_setting('test.b'))::text,true);
insert into public.profiles(id,full_name) values(auth.uid(),'Teste B');
select public.create_tenant('Teste B','teste-'||auth.uid());
do $$
begin
  if exists(select 1 from public.services) or exists(select 1 from public.gallery)
     or exists(select 1 from public.blocked_times) or (select count(*) from public.business_hours) <> 7
    then raise exception 'Isolamento'; end if;
  begin
    insert into public.services(tenant_id,name,price,duration_minutes)
      values(current_setting('test.company')::uuid,'Teste',10,20);
    raise exception 'Inserção indevida';
  exception when insufficient_privilege then null; end;
end $$;
reset role;
insert into public.tenant_members(tenant_id,user_id,role)
values(current_setting('test.company')::uuid,current_setting('test.b')::uuid,'employee');
set local role authenticated;
do $$
begin
  update public.services set price=1 where tenant_id=current_setting('test.company')::uuid;
  if found then raise exception 'Funcionário editou'; end if;
end $$;
reset role;
update public.tenant_members set role='manager' where tenant_id=current_setting('test.company')::uuid and user_id=current_setting('test.b')::uuid;
set local role authenticated;
do $$
begin
  update public.services set price=130 where tenant_id=current_setting('test.company')::uuid;
  if not found then raise exception 'Gerente sem acesso'; end if;
end $$;
set local role anon;
do $$
begin
  if exists(select 1 from public.gallery where tenant_id=current_setting('test.company')::uuid)
    then raise exception 'Página privada'; end if;
  begin
    perform reason from public.blocked_times;
    raise exception 'Motivo exposto';
  exception when insufficient_privilege then null; end;
end $$;
reset role;
update public.tenants set is_published=true where id=current_setting('test.company')::uuid;
set local role anon;
do $$
declare company uuid := current_setting('test.company')::uuid;
begin
  if (select count(*) from public.business_hours where tenant_id=company) <> 7
    or (select count(*) from public.services where tenant_id=company) <> 1
    or (select count(*) from public.gallery where tenant_id=company) <> 1
    then raise exception 'Catálogo público'; end if;
end $$;
reset role;
select 'OK' as configuracoes;
rollback;
