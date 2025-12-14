--*********************************************************************************************************************
-- non-repeatable read
-- Транзакция 2
begin;
update avito.owners
set last_name = 'Updated_Last'
where id = 3000;
commit;

--*********************************************************************************************************************
-- non-repeatable read fix
begin;
update avito.owners
set last_name = 'Updated_Last2'
where id = 1;
commit;

--*********************************************************************************************************************
-- фантомные чтения
begin;

-- добавляем нового владельца с нужной фамилией
insert into avito.passports (series, number)
values (1111, 222222);

insert into avito.owners (first_name, last_name, passport_id)
values ('New_Owner', 'Last_199', currval('avito.passports_id_seq'));

commit;