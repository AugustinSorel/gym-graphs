delete from password_reset_sessions
where id = $1
  and secret_hash = $2
  and user_identity_verified_at is not null
  and created_at > statement_timestamp() - ($3::integer * interval '1 second')
returning user_id;
