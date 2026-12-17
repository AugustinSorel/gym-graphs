delete from account_deletion_sessions
where id = $1
  and auth_session_id = $2
  and secret_hash = $3;
