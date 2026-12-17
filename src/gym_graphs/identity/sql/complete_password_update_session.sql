-- Lock the user first, as password reset does, to serialize password changes.
with locked_user as (
    select u.id
    from users u
    join auth_sessions s on s.user_id = u.id
    where s.id = $2
    for update of u
), consumed_session as (
    delete from password_update_sessions p
    using auth_sessions s, locked_user u
    where p.id = $1
      and p.auth_session_id = s.id
      and s.id = $2
      and s.user_id = u.id
      and p.secret_hash = $3
      and p.user_identity_verified_at is not null
      and p.created_at > statement_timestamp() - ($5::integer * interval '1 second')
      and s.last_active_at > statement_timestamp() - ($6::integer * interval '1 second')
    returning s.user_id
)
update users u
set password_hash = $4
from consumed_session c
where u.id = c.user_id
returning u.id;
