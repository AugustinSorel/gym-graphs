update password_reset_sessions
set user_identity_verified_at = now()
where id = $1
  and user_identity_verified_at is null
  and created_at > statement_timestamp() - ($2::integer * interval '1 second')
returning id;
