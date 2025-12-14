insert into avito.owners(first_name, last_name)
values ('Иван', 'Бездомный');

update avito.owners
set last_name = 'Безмамный'
where first_name = 'Иван' and last_name = 'Бездомный';

delete from avito.owners
where last_name = 'Безмамный';