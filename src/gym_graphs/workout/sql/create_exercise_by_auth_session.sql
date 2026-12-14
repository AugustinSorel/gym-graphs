with owner as (
    select user_id from auth_sessions where id = $1
),
selected_tags as (
    select t.id
    from tags t
    join owner o on o.user_id = t.user_id
    where t.id = any($3::integer[])
),
validation as (
    select not exists (
        select 1 from unnest($3::integer[]) as requested(id)
        where not exists (select 1 from selected_tags t where t.id = requested.id)
    ) as tags_valid
),
inserted as (
    insert into exercises (user_id, name)
    select o.user_id, $2 from owner o, validation v
    where v.tags_valid
    on conflict (user_id, name) do nothing
    returning id
),
associations as (
    insert into exercise_tags (exercise_id, tag_id)
    select e.id, t.id from inserted e, selected_tags t
)
select v.tags_valid, exists(select 1 from inserted) as created
from owner o, validation v;
