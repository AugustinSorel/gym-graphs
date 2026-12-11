update sign_up_sessions
set email_address_verified_at = statement_timestamp()
where id = $1
  and secret_hash = $2
  and email_address_verification_code = $3
  and email_address_verified_at is null
  and created_at > statement_timestamp() - ($4::integer * interval '1 second')
returning id;
