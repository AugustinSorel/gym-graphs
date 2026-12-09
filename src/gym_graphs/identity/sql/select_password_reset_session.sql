select * from password_reset_sessions
where id = $1
  and created_at > statement_timestamp() - ($2::integer * interval '1 second');
