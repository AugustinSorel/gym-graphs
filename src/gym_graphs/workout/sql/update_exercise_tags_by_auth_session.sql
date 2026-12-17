with owned_exercise as (
    select e.id, e.user_id
    from exercises e
    join auth_sessions s on s.user_id = e.user_id
    where s.id = $1 and e.id = $2
),
selected_tags as (
    select t.id
    from tags t
    join owned_exercise e on e.user_id = t.user_id
    where t.id = any($3::integer[])
),
validation as (
    select not exists (
        select 1 from unnest($3::integer[]) as requested(id)
        where not exists (select 1 from selected_tags t where t.id = requested.id)
    ) as tags_valid
),
removed as (
    delete from exercise_tags et
    using owned_exercise e, validation v
    where et.exercise_id = e.id and v.tags_valid
        and not (et.tag_id = any($3::integer[]))
),
inserted as (
    insert into exercise_tags (exercise_id, tag_id)
    select e.id, t.id from owned_exercise e, selected_tags t, validation v
    where v.tags_valid
    on conflict (exercise_id, tag_id) do nothing
)
select v.tags_valid from owned_exercise e, validation v;
