--*****************************************************************************************************************
-- Создаем тестовые данные для Avito
do
$$
    declare
        v_passport_id integer;
        v_owner_id    integer;
        v_tenant_id   integer;
    begin
        for i in 1..500000
            loop
                -- создаем паспорта
                insert into avito.passports (series, number)
                values (floor(random() * 9000 + 1000), floor(random() * 900000 + 100000))
                returning id into v_passport_id;

                -- создаем владельцев
                insert into avito.owners (first_name, last_name, passport_id)
                values ('Owner_' || i, 'Last_' || i, v_passport_id)
                returning id into v_owner_id;

                -- создаем арендаторов
                insert into avito.tenants (first_name, last_name, passport_id)
                values ('Tenant_' || i, 'TLast_' || i, v_passport_id)
                returning id into v_tenant_id;

                -- создаем объекты
                insert into avito.objects (type, owner_id)
                values (case when i % 2 = 0 then 'flat'::avito.object_type else 'house'::avito.object_type end,
                        v_owner_id);
            end loop;
    end
$$;

-- Проверяем
select count(*)
from avito.owners;
select count(*)
from avito.objects;

--*****************************************************************************************************************
-- Индекс 1: Поиск владельцев по фамилии
explain analyze
select *
from avito.owners
where last_name = 'Last_500';

-- Gather  (cost=1000.00..9319.84 rows=2 width=31) (actual time=3.186..37.813 rows=3 loops=1)
--   Workers Planned: 2
--   Workers Launched: 2
--   ->  Parallel Seq Scan on owners  (cost=0.00..8319.64 rows=1 width=31) (actual time=5.249..12.337 rows=1 loops=3)
--         Filter: ((last_name)::text = 'Last_500'::text)
--         Rows Removed by Filter: 210344
-- Planning Time: 0.571 ms
-- Execution Time: 37.833 ms


create index idx_owners_last_name on avito.owners using btree (last_name);

explain analyze
select *
from avito.owners
where last_name = 'Last_500';

-- Index Scan using idx_owners_last_name on owners  (cost=0.42..12.41 rows=2 width=31) (actual time=0.040..0.050 rows=3 loops=1)
--   Index Cond: ((last_name)::text = 'Last_500'::text)
-- Planning Time: 0.195 ms
-- Execution Time: 0.078 ms

--*****************************************************************************************************************
-- Индекс 2: Поиск по диапазону дат в договорах
do
$$
    declare
        v_owner_id  integer;
        v_tenant_id integer;
        v_object_id integer;
    begin
        for i in 1..1000
            loop
                select id into v_owner_id from avito.owners order by random() limit 1;
                select id into v_tenant_id from avito.tenants order by random() limit 1;
                select id into v_object_id from avito.objects order by random() limit 1;

                insert into avito.contract (start_date, finish_date, owner_id, tenant_id, object_id)
                values (current_date - (floor(random() * 365) || ' days')::interval,
                        current_date + (floor(random() * 365) || ' days')::interval,
                        v_owner_id,
                        v_tenant_id,
                        v_object_id);
            end loop;
    end
$$;

select count(*) from avito.contract;

explain analyze
select *
from avito.contract
where start_date between '2024-01-01' and '2024-06-30';

-- Seq Scan on contract  (cost=0.00..11.20 rows=280 width=24) (actual time=0.018..0.087 rows=40 loops=1)
--   Filter: ((start_date >= '2024-01-01'::date) AND (start_date <= '2024-06-30'::date))
--   Rows Removed by Filter: 1000
-- Planning Time: 0.094 ms
-- Execution Time: 0.113 ms


create index idx_contract_start_date on avito.contract using btree (start_date);

-- explain analyze
-- select *
-- from avito.contract
-- where start_date between '2024-01-01' and '2024-06-30';
--
-- Bitmap Heap Scan on contract  (cost=4.73..21.39 rows=44 width=24) (actual time=0.014..0.018 rows=40 loops=1)
--   Recheck Cond: ((start_date >= '2024-01-01'::date) AND (start_date <= '2024-06-30'::date))
--   Heap Blocks: exact=1
--   ->  Bitmap Index Scan on idx_contract_start_date  (cost=0.00..4.72 rows=44 width=0) (actual time=0.005..0.006 rows=40 loops=1)
--         Index Cond: ((start_date >= '2024-01-01'::date) AND (start_date <= '2024-06-30'::date))
-- Planning Time: 0.310 ms
-- Execution Time: 0.043 ms


--*****************************************************************************************************************
-- Индекс 3: Для сложного запроса с JOIN
explain analyze
select o.first_name, o.last_name, count(c.id) as contract_count
from avito.owners o
         join avito.contract c on c.owner_id = o.id
where o.last_name like 'Last_1%'
group by o.id, o.first_name, o.last_name;

-- GroupAggregate  (cost=7373.38..7376.86 rows=199 width=35) (actual time=6.046..6.106 rows=210 loops=1)
--   Group Key: o.id
--   ->  Sort  (cost=7373.38..7373.88 rows=199 width=31) (actual time=6.038..6.050 rows=213 loops=1)
--         Sort Key: o.id
--         Sort Method: quicksort  Memory: 37kB
--         ->  Nested Loop  (cost=0.43..7365.78 rows=199 width=31) (actual time=0.019..5.964 rows=213 loops=1)
--               ->  Seq Scan on contract c  (cost=0.00..26.40 rows=1040 width=8) (actual time=0.006..0.092 rows=1040 loops=1)
--               ->  Memoize  (cost=0.43..7.16 rows=1 width=27) (actual time=0.005..0.005 rows=0 loops=1040)
--                     Cache Key: c.owner_id
--                     Cache Mode: logical
--                     Hits: 17  Misses: 1023  Evictions: 0  Overflows: 0  Memory Usage: 81kB
--                     ->  Index Scan using owners_pkey on owners o  (cost=0.42..7.15 rows=1 width=27) (actual time=0.005..0.005 rows=0 loops=1023)
--                           Index Cond: (id = c.owner_id)
--                           Filter: ((last_name)::text ~~ 'Last_1%'::text)
--                           Rows Removed by Filter: 1
-- Planning Time: 0.432 ms
-- Execution Time: 6.161 ms

create index idx_contract_owner_id on avito.contract using btree (owner_id);

explain analyze
select o.first_name, o.last_name, count(c.id) as contract_count
from avito.owners o
         join avito.contract c on c.owner_id = o.id
where o.last_name like 'Last_1%'
group by o.id, o.first_name, o.last_name;


-- GroupAggregate  (cost=0.71..7441.61 rows=199 width=35) (actual time=0.036..3.326 rows=210 loops=1)
--   Group Key: o.id
--   ->  Nested Loop  (cost=0.71..7438.63 rows=199 width=31) (actual time=0.030..3.270 rows=213 loops=1)
--         ->  Index Scan using idx_contract_owner_id on contract c  (cost=0.28..99.25 rows=1040 width=8) (actual time=0.004..0.242 rows=1040 loops=1)
--         ->  Memoize  (cost=0.43..7.16 rows=1 width=27) (actual time=0.003..0.003 rows=0 loops=1040)
--               Cache Key: c.owner_id
--               Cache Mode: logical
--               Hits: 17  Misses: 1023  Evictions: 0  Overflows: 0  Memory Usage: 81kB
--               ->  Index Scan using owners_pkey on owners o  (cost=0.42..7.15 rows=1 width=27) (actual time=0.003..0.003 rows=0 loops=1023)
--                     Index Cond: (id = c.owner_id)
--                     Filter: ((last_name)::text ~~ 'Last_1%'::text)
--                     Rows Removed by Filter: 1
-- Planning Time: 0.310 ms
-- Execution Time: 3.365 ms


--*****************************************************************************************************************
-- Удаляем индексы
drop index if exists avito.idx_owners_last_name;
drop index if exists avito.idx_contract_start_date;
drop index if exists avito.idx_contract_owner_id;