select * from sign_up_sessions
where id = $1
  and created_at > statement_timestamp() - ($2::integer * interval '1 second');
