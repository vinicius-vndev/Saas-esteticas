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

insert into public.vehicles(tenant_id,customer_id,brand,model)
 select current_setting('test.company')::uuid,current_setting('test.customer')::uuid,'Teste',n::text from generate_series(1,3) n;
insert into public.services(tenant_id,name,price,duration_minutes)
 select current_setting('test.company')::uuid,n,p,60 from (values ('A',100),('B',50)) s(n,p);
update public.business_hours set is_closed=false,open_time='08:00',close_time='18:00',
 break_start='12:00',break_end='13:00' where tenant_id=current_setting('test.company')::uuid;
select set_config('test.time',(((now() at time zone 'America/Sao_Paulo')::date+3+time '08:00')
 at time zone 'America/Sao_Paulo')::text,true);

do $$
declare
 t uuid:=current_setting('test.company')::uuid;
 c uuid:=current_setting('test.customer')::uuid;
 d timestamptz:=current_setting('test.time')::timestamptz;
 v uuid; s uuid[]; x uuid; r uuid:=gen_random_uuid(); m text;
begin
 select id into v from public.vehicles where tenant_id=t limit 1;
 select array_agg(id) into s from public.services where tenant_id=t;
 x:=public.request_appointment(t,c,v,d,s);
 perform set_config('test.booking',x::text,true);
 begin
  perform public.record_payment(t,x,10,'pix');
  raise exception 'Pedido pendente aceito';
 exception when invalid_parameter_value then null; end;
 perform public.set_appointment_status(t,x,'confirmed');
 perform public.record_payment(t,x,50,'pix',null,r);
 perform public.record_payment(t,x,50,'pix',null,r);
 if (select balance_due from public.payment_summary where appointment_id=x) is distinct from 100
   then raise exception 'Saldo parcial ou duplicação'; end if;
 foreach m in array array['cash','credit_card','debit_card','bank_transfer'] loop
   perform public.record_payment(t,x,25,m);
 end loop;
 if (select balance_due from public.payment_summary where appointment_id=x) is distinct from 0
   then raise exception 'Saldo final'; end if;
 begin
  perform public.record_payment(t,x,0.01,'pix');
  raise exception 'Excedeu o total';
 exception when invalid_parameter_value then null; end;
 begin
  update public.payments set amount=1 where id=r;
  raise exception 'Edição direta';
 exception when insufficient_privilege then null; end;
 perform public.void_payment(t,r,'Lançamento incorreto');
 if (select balance_due from public.payment_summary where appointment_id=x) is distinct from 50
    or not exists(select from public.payments where id=r and status='voided' and voided_by=auth.uid())
   then raise exception 'Anulação incorreta'; end if;
 begin
  perform public.record_payment(t,x,0,'pix');
  raise exception 'Valor zero';
 exception when invalid_parameter_value then null; end;
 begin
  perform public.record_payment(t,x,1,'outro');
  raise exception 'Método inválido';
 exception when check_violation then null; end;
end $$;
select set_config('request.jwt.claims',json_build_object('sub',current_setting('test.b'))::text,true);
insert into public.profiles(id,full_name) values(auth.uid(),'Teste B');
select set_config('test.other',public.create_tenant('Teste B','teste-'||auth.uid())::text,true);
do $$
begin
 if exists(select from public.payments) or exists(select from public.payment_summary)
 then raise exception 'Leitura externa'; end if;
 begin
  perform public.record_payment(current_setting('test.other')::uuid,current_setting('test.booking')::uuid,1,'pix');
  raise exception 'Vínculo externo';
 exception when invalid_parameter_value then null; end;
end $$;
reset role;
insert into public.tenant_members(tenant_id,user_id,role)
values(current_setting('test.company')::uuid,current_setting('test.b')::uuid,'employee');
set local role authenticated;
do $$
begin
 if exists(select from public.payments) or exists(select from public.payment_summary)
 then raise exception 'Funcionário acessou financeiro'; end if;
 begin
  perform public.record_payment(current_setting('test.company')::uuid,current_setting('test.booking')::uuid,1,'pix');
  raise exception 'Funcionário registrou';
 exception when insufficient_privilege then null; end;
end $$;
reset role;
update public.tenant_members set role='manager'
 where tenant_id=current_setting('test.company')::uuid and user_id=current_setting('test.b')::uuid;
set local role authenticated;
do $$
declare t uuid:=current_setting('test.company')::uuid; x uuid:=current_setting('test.booking')::uuid; r uuid;
begin
 r:=public.record_payment(t,x,50,'pix');
 begin
  perform public.void_payment(t,r,'Teste');
  raise exception 'Gerente anulou';
 exception when insufficient_privilege then null; end;
 perform public.set_appointment_status(t,x,'cancelled');
 if not exists(select from public.payment_summary where appointment_id=x and needs_review and total_paid=150 and balance_due=0)
 then raise exception 'Cancelamento com recebimento'; end if;
end $$;
set local role anon;
do $$
begin
 begin
  perform id from public.payments;
  raise exception 'Leitura pública';
 exception when insufficient_privilege then null; end;
end $$;
reset role;
select 'OK' as financeiro;
rollback;
