with owner as (
    select user_id
    from auth_sessions
    where id = $1
),
inserted as (
    insert into tags (user_id, name)
    select user_id, $2
    from owner
    on conflict (user_id, name) do nothing
    returning id
)
select exists(select 1 from inserted) as created
from owner;
