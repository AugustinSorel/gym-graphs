delete from users u
using auth_sessions s, account_deletion_sessions d
where d.id = $1
  and d.auth_session_id = s.id
  and s.id = $2
  and s.user_id = u.id
  and d.secret_hash = $3
  and d.user_identity_verified_at is not null
  and d.created_at > statement_timestamp() - ($4::integer * interval '1 second')
  and s.last_active_at > statement_timestamp() - ($5::integer * interval '1 second')
returning u.id;
