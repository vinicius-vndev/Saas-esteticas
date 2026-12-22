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
 h interval:=interval '1 hour';
 v uuid[]; s uuid[]; x uuid; y uuid; z uuid;
begin
 select array_agg(id order by model) into v from public.vehicles where tenant_id=t;
 select array_agg(id order by name) into s from public.services where tenant_id=t;
 insert into public.blocked_times(tenant_id,start_at,end_at) values(t,d+6*h,d+7*h);
 if public.check_slot(t,d-h,s) or public.check_slot(t,d+3*h,s) or public.check_slot(t,d+5*h,s)
   or public.check_slot(t,d+9*h,s) or public.check_slot(t,now()-interval '1 day',s) then
   raise exception 'Expediente, intervalo, bloqueio ou passado'; end if;
 x:=public.request_appointment(t,c,v[1],d,s);
 if public.check_slot(t,d,s,v[1]) then raise exception 'Veículo duplicado'; end if;
 y:=public.request_appointment(t,c,v[2],d,array[s[1]]);
 z:=public.request_appointment(t,c,v[2],d+h,array[s[1]]);
 if public.check_slot(t,d,s) or not public.check_slot(t,d+2*h,s) then raise exception 'Capacidade'; end if;
 begin
   perform public.request_appointment(t,c,v[3],d,s);
   raise exception 'Reserva excedente';
 exception when sqlstate 'P0002' then null; end;
 perform public.set_appointment_status(t,x,'confirmed');
 perform public.set_appointment_status(t,x,'cancelled');
 if not public.check_slot(t,d,s) then raise exception 'Pico calculado incorretamente'; end if;
 perform public.set_appointment_status(t,y,'rejected','Teste');
 if not public.check_slot(t,d,array[s[1]],v[2]) then raise exception 'Recusa não liberou'; end if;
 update public.services set price=999,duration_minutes=20 where tenant_id=t;
 if not exists(select from public.appointments where id=x and approved_by=auth.uid() and total_price=150 and end_at=d+2*h)
    or (select sum(price) from public.appointment_services where appointment_id=x)<>150
    or (select status from public.appointments where id=z)<>'pending'
    then raise exception 'Histórico ou aprovação'; end if;
 begin
   update public.appointments set status='completed' where id=z;
   raise exception 'Alteração direta';
 exception when insufficient_privilege then null; end;
end $$;
select set_config('request.jwt.claims', json_build_object('sub',current_setting('test.b'))::text,true);
do $$
begin
 if exists(select from public.appointments) or exists(select from public.appointment_services)
 then raise exception 'Leitura externa'; end if;
 begin
   perform public.request_appointment(current_setting('test.company')::uuid,null,null,now(),null);
   raise exception 'Escrita externa';
 exception when insufficient_privilege then null; end;
end $$;
reset role;
select 'OK' as agenda;
rollback;
