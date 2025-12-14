--*********************************************************************************************************************
-- non-repeatable read демонстрация
-- Транзакция 1
begin;
select * from avito.owners where id = 3000;

-- идем в другую сессию

-- Транзакция 1 снова читает
select * from avito.owners where id = 3000;
-- результат изменился → non-repeatable read
commit;

--*********************************************************************************************************************
-- non-repeatable read fix
begin isolation level repeatable read;
select first_name, last_name from avito.owners where id = 3000;

-- идем в другую сессию

select first_name, last_name from avito.owners where id = 3000;
-- результат прежний
commit;

--*********************************************************************************************************************
-- фантомные чтения демонстрация
begin isolation level read committed;

select count(*) from avito.owners where last_name like 'Last_1%';
-- идем в другую сессию 122346

select count(*) from avito.owners where last_name like 'Last_1%';
-- +1 запись 122347
commit;

--*********************************************************************************************************************
-- фантомные чтения fix
begin isolation level repeatable read;

select count(*) from avito.owners where last_name like 'Last_1%';
-- идем в другую сессию

select count(*) from avito.owners where last_name like 'Last_1%';
-- не появилась новая запись
commit;
