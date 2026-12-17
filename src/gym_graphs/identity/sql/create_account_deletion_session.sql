insert into account_deletion_sessions (auth_session_id, secret_hash)
select s.id, $2
from auth_sessions s
where s.id = $1
  and s.last_active_at > statement_timestamp() - ($3::integer * interval '1 second')
returning id;
