update auth_sessions
set last_active_at = greatest(last_active_at, statement_timestamp())
where id = $1
  and secret_hash = $2
  and last_active_at > statement_timestamp() - ($3::integer * interval '1 second')
returning id;
