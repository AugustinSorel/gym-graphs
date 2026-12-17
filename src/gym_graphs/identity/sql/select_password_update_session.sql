select p.id, p.auth_session_id, p.secret_hash, p.user_identity_verified_at, u.email_address
from password_update_sessions p
join auth_sessions s on s.id = p.auth_session_id
join users u on u.id = s.user_id
where p.id = $1
  and p.auth_session_id = $2
  and p.created_at > statement_timestamp() - ($3::integer * interval '1 second');
