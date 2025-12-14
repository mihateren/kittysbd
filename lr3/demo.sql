--1
select *
from avito.create_advertisement_safe(
        'Тестовая квартира',
        50000.0,
        'Описание',
        68,
        67
     );

--2
select *
from avito.get_owner_stats(68);


--3
insert into avito.reviews (description, estimation, tenant_id, object_id)
values ('Тестовый отзыв', 10, 1, 1);

--4

insert into avito.passports (series, number)
values (4500, 123456)
returning id;

insert into avito.owners (first_name, last_name, passport_id)
values ('Александр', 'Смирнов', 180)
returning id;

insert into avito.objects (type, owner_id)
values ('house', 100)
returning id;

insert into avito.advertisements (title, cost, description, owner_id, object_id)
values ('Аудируемое объявление', 100000.0, 'Тест', 100, 129);

update avito.advertisements
set cost = 40000.0
where title = 'Аудируемое объявление';

select id, title, cost, last_modified, modified_by
from avito.advertisements
where title = 'Аудируемое объявление';