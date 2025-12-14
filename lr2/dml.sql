select *
from avito.owners
where length(first_name) > 6;

select avg(cost)
from avito.advertisements;

select sum(cost)
from avito.advertisements
where object_id in (select id
                    from avito.objects
                    where type = 'flat');

-- вывести овнер айди у которых стоимость квартиры минимальная
select owner_id
from avito.advertisements
where object_id in (select id
                    from avito.objects
                    where type = 'flat')
order by cost
limit 1;

select owner_id, count(id)
from avito.advertisements
group by owner_id;

select owners.first_name, owners.last_name
from avito.owners
         join avito.advertisements on owners.id = advertisements.owner_id
group by owners.id
having count(advertisements.id) > 2;

select advertisements.id, title, cost, description, type from avito.advertisements
join avito.objects on advertisements.object_id = objects.id;

select type, avg(cost) from avito.advertisements
left join avito.objects on advertisements.object_id = objects.id
group by type;

-- вывести среднюю оценку отзывов по каждому объекту\
create or replace view avito.huinya as
select object_id, avg(estimation)
from avito.reviews
group by object_id
order by object_id desc;

select *
from avito.huinya;

create or replace view avito.information as
    select first_name, last_name, start_date from avito.owners
join avito.contract on owners.id = contract.owner_id;

select first_name, last_name, max(start_date)
from avito.information
group by first_name, last_name;

truncate avito.advertisements;
select * from avito.owners  cross join avito.advertisements on owners.id = advertisements.owner_id;