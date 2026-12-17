select d.id, d.auth_session_id, d.secret_hash, d.user_identity_verified_at, u.email_address
from account_deletion_sessions d
join auth_sessions s on s.id = d.auth_session_id
join users u on u.id = s.user_id
where d.id = $1
  and d.auth_session_id = $2
  and d.created_at > statement_timestamp() - ($3::integer * interval '1 second');
