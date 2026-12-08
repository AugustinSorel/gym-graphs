-- +goose Up
create table exercises(
    id integer generated always as identity primary key not null,
    user_id integer references users(id) on delete cascade not null,
    name text not null,
    updated_at timestamp default (now() at time zone 'UTC') not null,
    created_at timestamp default (now() at time zone 'UTC') not null,
    unique (user_id, name)
);

create trigger update_exercises_modtime
before update on exercises
for each row
execute function update_modified_column();

-- +goose Down
drop table if exists exercises;
