-- Lock only the user first so concurrent resets cannot lock each other's sessions.
with locked_user as (
    select u.id
    from users u
    join password_reset_sessions s on s.user_id = u.id
    where s.id = $1
    for update of u
)
delete from password_reset_sessions as s
using locked_user
where s.id = $1
  and s.user_id = locked_user.id
  and s.secret_hash = $2
  and s.user_identity_verified_at is not null
  and s.created_at > statement_timestamp() - ($3::integer * interval '1 second')
returning s.user_id;
