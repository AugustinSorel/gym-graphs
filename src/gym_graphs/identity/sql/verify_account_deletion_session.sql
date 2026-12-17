-- Keep the checked password current while marking the deletion session verified.
with checked_user as (
    select u.id
    from users u
    join auth_sessions s on s.user_id = u.id
    where s.id = $2 and u.password_hash = $4
    for update of u
)
update account_deletion_sessions p
set user_identity_verified_at = statement_timestamp()
from auth_sessions s, checked_user u
where p.id = $1
  and p.auth_session_id = s.id
  and s.id = $2
  and s.user_id = u.id
  and p.secret_hash = $3
  and p.user_identity_verified_at is null
  and p.created_at > statement_timestamp() - ($5::integer * interval '1 second')
  and s.last_active_at > statement_timestamp() - ($6::integer * interval '1 second')
returning p.id;
