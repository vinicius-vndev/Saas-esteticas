begin;
select set_config('test.a',gen_random_uuid()::text,true),
       set_config('test.b',gen_random_uuid()::text,true);
insert into auth.users(id) values (current_setting('test.a')::uuid),(current_setting('test.b')::uuid);
set local role authenticated;
select set_config('request.jwt.claims', json_build_object('sub',current_setting('test.a'))::text,true);
insert into public.profiles(id,full_name) values(auth.uid(),'Teste A');
select set_config('test.company',public.create_tenant('Teste A','teste-'||auth.uid(),2)::text,true);
with c as (
  insert into public.customers(tenant_id,full_name,phone)
    values(current_setting('test.company')::uuid,'Cliente A','11900000000') returning id
) select set_config('test.customer',id::text,true) from c;
insert into public.vehicles(tenant_id, customer_id, brand, model)
  select current_setting('test.company')::uuid,current_setting('test.customer')::uuid,brand,model
  from (values ('Honda','Civic'),('Jeep','Compass')) as cars(brand,model);
do $$
begin
  if (select count(*) from public.vehicles) <> 2 then raise exception 'Múltiplos veículos'; end if;
  begin
    delete from public.customers where id=current_setting('test.customer')::uuid;
    raise exception 'Cliente com veículos excluído';
  exception when foreign_key_violation then null; end;
end $$;
select set_config('request.jwt.claims', json_build_object('sub',current_setting('test.b'))::text,true);
insert into public.profiles(id,full_name) values(auth.uid(),'Teste B');
select set_config('test.other',public.create_tenant('Teste B','teste-'||auth.uid())::text,true);
do $$
begin
  if exists(select 1 from public.customers) or exists(select 1 from public.vehicles)
    then raise exception 'Vazamento entre empresas'; end if;
  begin
    insert into public.vehicles(tenant_id,customer_id,brand,model)
      values(current_setting('test.other')::uuid,current_setting('test.customer')::uuid,'VW','Golf');
    raise exception 'Vínculo entre empresas';
  exception when foreign_key_violation then null; end;
  begin
    insert into public.customers(tenant_id,full_name,phone)
      values(current_setting('test.company')::uuid,'Teste','123');
    raise exception 'Cadastro em outra empresa';
  exception when insufficient_privilege then null; end;
end $$;
reset role;
insert into public.tenant_members(tenant_id,user_id,role)
values(current_setting('test.company')::uuid,current_setting('test.b')::uuid,'employee');
set local role authenticated;
do $$
begin
  if (select count(*) from public.vehicles) <> 2 then raise exception 'Leitura do funcionário'; end if;
  update public.customers set notes='Teste' where tenant_id=current_setting('test.company')::uuid;
  if found then raise exception 'Funcionário editou'; end if;
end $$;
reset role;
update public.tenant_members set role='manager'
where tenant_id=current_setting('test.company')::uuid and user_id=current_setting('test.b')::uuid;
set local role authenticated;
do $$
begin
  update public.vehicles set color='Preto' where tenant_id=current_setting('test.company')::uuid;
  if not found then raise exception 'Gerente sem edição'; end if;
  delete from public.vehicles where tenant_id=current_setting('test.company')::uuid;
  if found then raise exception 'Gerente excluiu'; end if;
end $$;
reset role;
update public.tenant_members set is_active=false
where tenant_id=current_setting('test.company')::uuid and user_id=current_setting('test.b')::uuid;
update public.tenants set is_published=true where id=current_setting('test.company')::uuid;
set local role authenticated;
do $$
begin
  if exists(select 1 from public.customers) or exists(select 1 from public.vehicles)
    then raise exception 'Acesso após desativação'; end if;
end $$;
set local role anon;
do $$
begin
  begin
    perform id from public.vehicles;
    raise exception 'Veículos públicos';
  exception when insufficient_privilege then null; end;
  begin
    perform phone from public.customers;
    raise exception 'Telefones públicos';
  exception when insufficient_privilege then null; end;
end $$;
reset role;
select 'OK' as clientes_veiculos;
rollback;
