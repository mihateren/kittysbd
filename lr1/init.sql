create schema if not exists avito;

create table if not exists avito.owners
(
    id          integer generated always as identity primary key,
    first_name  varchar(33),
    last_name   varchar(33),
    passport_id integer
);

create table if not exists avito.passports
(
    id     integer generated always as identity primary key,
    series integer,
    number integer
);

create table if not exists avito.tenants
(
    id          integer generated always as identity primary key,
    first_name  varchar(33),
    last_name   varchar(33),
    passport_id integer
);

create table if not exists avito.advertisements
(
    id          integer generated always as identity primary key,
    title       varchar(250),
    cost        float,
    description text,
    owner_id    integer,
    object_id   integer
);

create table if not exists avito.contract
(
    id          integer generated always as identity primary key,
    start_date  date,
    finish_date date,
    owner_id    integer,
    tenant_id   integer,
    object_id   integer
);

create table if not exists avito.reviews
(
    id          integer generated always as identity primary key,
    description text,
    estimation  integer,
    tenant_id   integer,
    object_id   integer
);

create table if not exists avito.objects
(
    id       integer generated always as identity primary key,
    type     avito.object_type,
    owner_id integer
);

alter table avito.owners
    add constraint fk_owner_passport
        foreign key (passport_id) references avito.passports (id)
            on delete cascade;

alter table avito.tenants
    add constraint fk_tenant_passport
        foreign key (passport_id) references avito.passports (id)
            on delete cascade;

alter table avito.advertisements
    add constraint fk_advertisements_owner
        foreign key (owner_id) references avito.owners (id)
            on delete cascade,
    add constraint fk_advertisements_object
        foreign key (object_id) references avito.objects (id)
            on delete cascade;

alter table avito.contract
    add constraint fk_contract_owner
        foreign key (owner_id) references avito.owners (id)
            on delete cascade,
    add constraint fk_contract_tenant
        foreign key (tenant_id) references avito.tenants (id)
            on delete cascade,
    add constraint fk_contract_object
        foreign key (object_id) references avito.objects (id)
            on delete cascade;

alter table avito.reviews
    add constraint fk_reviews_tenant
        foreign key (tenant_id) references avito.tenants (id)
            on delete cascade,
    add constraint fk_reviews_object
        foreign key (object_id) references avito.objects (id)
            on delete cascade;

alter table avito.objects
    add constraint fk_objects_owner
        foreign key (owner_id) references avito.owners (id)
            on delete cascade;
