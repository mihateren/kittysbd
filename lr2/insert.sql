truncate table avito.advertisements cascade;
truncate table avito.contract cascade;
truncate table avito.objects cascade;
truncate table avito.owners cascade;
truncate table avito.passports cascade;
truncate table avito.reviews cascade;
truncate table avito.tenants cascade;

do
$$
    declare
        v_passport_id integer;
    begin
        for i in 1..33
            loop
                insert into avito.passports(series, number)
                values ((random() * 900000 + 100000)::integer,
                        (random() * 900000 + 100000)::integer)
                returning id into v_passport_id;
                insert into avito.owners(first_name, last_name, passport_id)
                values ('Name_' || i,
                        'Last_' || i,
                        v_passport_id);
            end loop;
    end;
$$;

do
$$
    declare
        v_passport_id integer;
    begin
        for i in 1..40
            loop

                insert into avito.passports(series, number)
                values ((random() * 9000 + 1000)::int,
                        (random() * 900000 + 100000)::int)
                returning id into v_passport_id;

                insert into avito.tenants(first_name, last_name, passport_id)
                values ('TenantName_' || i,
                        'TenantLast_' || i,
                        v_passport_id);

            end loop;
    end;
$$;

do
$$
    declare
        v_owner       record;
        count_objects int;
        v_type        avito.object_type;
    begin
        for v_owner in select id from avito.owners
            loop
                count_objects := 1 + floor(random() * 3)::int;

                for i in 1..count_objects
                    loop

                        if random() < 0.5 then v_type := 'flat'; else v_type := 'house'; end if;

                        insert into avito.objects(type, owner_id)
                        values (v_type, v_owner.id);
                    end loop;
            end loop;
    end;
$$;

insert into avito.advertisements(title, cost, description, owner_id, object_id)
select 'Объявление #' || o.id,
       (random() * 90000 + 10000)::int,
       'Описание объекта ' || o.id,
       o.owner_id,
       o.id
from avito.objects as o
order by random()
limit 70;

do
$$
    declare
        v_tenant  record;
        v_obj_id  int;
        v_start_d date;
        v_end_d   date;
        v_own_id  int;
    begin
        for v_tenant in select * from avito.tenants order by random() limit 50
            loop

                select id, owner_id
                into v_obj_id, v_own_id
                from avito.objects
                order by random()
                limit 1;

                v_start_d := date '2024-01-01';
                v_end_d := date '2024-01-10';

                insert into avito.contract(start_date, finish_date, owner_id, tenant_id, object_id)
                values (v_start_d, v_end_d, v_own_id, v_tenant.id, v_obj_id);

            end loop;
    end;
$$;

do
$$
    declare
        v_tenant record;
        v_obj_id int;
    begin
        for v_tenant in select * from avito.tenants order by random() limit 80 loop

                select id into v_obj_id
                from avito.objects
                order by random()
                limit 1;

                insert into avito.reviews(description, estimation, tenant_id, object_id)
                values (
                           'Отзыв от арендатора ' || v_tenant.id,
                           1 + floor(random() * 5)::int,
                           v_tenant.id,
                           v_obj_id
                       );

            end loop;
    end;
$$;




