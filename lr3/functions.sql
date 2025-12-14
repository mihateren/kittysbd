-- Функция для создания объявления с проверкой прав владельца
create or replace function avito.create_advertisement_safe(
    i_title varchar(250),
    i_cost float,
    i_description text,
    i_owner_id integer,
    i_object_id integer
) returns integer as $$
declare
    v_advertisement_id integer;
    v_object_owner_id integer;
begin
    -- Проверяем, что объект действительно принадлежит указанному владельцу
    select owner_id into v_object_owner_id
    from avito.objects
    where id = i_object_id;

    if v_object_owner_id is null then
        raise notice 'Ошибка: объект с id % не существует', i_object_id;
        return null;
    end if;

    if v_object_owner_id != i_owner_id then
        raise notice 'Бизнес-правило: объект % принадлежит другому владельцу (владелец: %)',
            i_object_id, v_object_owner_id;
        return null;
    end if;

    -- Проверяем, что стоимость положительная
    if i_cost <= 0 then
        raise notice 'Бизнес-правило: стоимость должна быть положительной';
        return null;
    end if;

    -- Создаем объявление
    insert into avito.advertisements(title, cost, description, owner_id, object_id)
    values (i_title, i_cost, i_description, i_owner_id, i_object_id)
    returning id into v_advertisement_id;

    return v_advertisement_id;

exception
    when foreign_key_violation then
        raise notice 'Ошибка: неверный внешний ключ (владелец или объект не существует)';
        return null;
    when unique_violation then
        raise notice 'Ошибка: дубликат объявления';
        return null;
    when others then
        raise notice 'Произошла неизвестная ошибка: %', sqlerrm;
        return null;
end;
$$ language plpgsql;

-- Функция для получения статистики по владельцу
create or replace function avito.get_owner_stats(
    i_owner_id integer
) returns table (
                    owner_id integer,
                    total_objects bigint,
                    active_advertisements bigint,
                    total_contracts bigint,
                    avg_review_estimation numeric
                ) as $$
begin
    return query
        select
            o.id as owner_id,
            count(distinct obj.id) as total_objects,
            count(distinct case when adv.id is not null then adv.id end) as active_advertisements,
            count(distinct c.id) as total_contracts,
            round(avg(r.estimation)::numeric, 2) as avg_review_estimation
        from avito.owners o
                 left join avito.objects obj on obj.owner_id = o.id
                 left join avito.advertisements adv on adv.object_id = obj.id
                 left join avito.contract c on c.object_id = obj.id
                 left join avito.reviews r on r.object_id = obj.id
        where o.id = i_owner_id
        group by o.id;

exception
    when others then
        raise notice 'Ошибка при получении статистики: %', sqlerrm;
        return;
end;
$$ language plpgsql;


-- Триггер для проверки оценки в отзыве (должна быть от 1 до 5)
create or replace function avito.check_review_estimation_safe()
    returns trigger as $$
begin
    if new.estimation < 1 or new.estimation > 5 then
        raise exception 'Бизнес-правило: оценка должна быть от 1 до 5';
    end if;

    -- Проверяем, что арендатор действительно арендовал этот объект
    if not exists (
        select 1
        from avito.contract c
        where c.tenant_id = new.tenant_id
          and c.object_id = new.object_id
    ) then
        raise exception 'Бизнес-правило: только арендаторы могут оставлять отзывы';
    end if;

    return new;

exception
    when unique_violation then
        raise notice 'Попытка создать дублирующийся отзыв';
        return null;
    when others then
        raise notice 'Ошибка при создании отзыва: %', sqlerrm;
        return null;
end;
$$ language plpgsql;

create trigger trg_check_review_estimation_safe
    before insert or update on avito.reviews
    for each row execute function avito.check_review_estimation_safe();


-- Добавляем поле для аудита
alter table avito.advertisements
    add column if not exists last_modified timestamp,
    add column if not exists modified_by varchar(100);

-- Функция триггера для аудита
create or replace function avito.audit_advertisement_changes_safe()
    returns trigger as $$
begin
    new.last_modified := current_timestamp;
    new.modified_by := current_user;

    -- Проверяем, что стоимость не снизилась более чем на 50%
    if old.cost is not null and new.cost < old.cost * 0.5 then
        raise notice 'Внимание: стоимость снижена более чем на 50%% (было: %, стало: %)',
            old.cost, new.cost;
    end if;

    return new;

exception
    when foreign_key_violation then
        raise notice 'Ошибка: неверный внешний ключ при обновлении объявления';
        return null;
    when others then
        raise notice 'Неизвестная ошибка при обновлении объявления: %', sqlerrm;
        return null;
end;
$$ language plpgsql;

create trigger trg_audit_advertisement_changes_safe
    before update on avito.advertisements
    for each row execute function avito.audit_advertisement_changes_safe();


