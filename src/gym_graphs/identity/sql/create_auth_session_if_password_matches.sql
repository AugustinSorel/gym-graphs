-- Keep the user locked through insertion so reset cannot miss this session.
with valid_user as (
    select id
    from users
    where id = $1
      and password_hash = $2
    for update
)
insert into auth_sessions (user_id, secret_hash)
select id, $3
from valid_user
returning id;
