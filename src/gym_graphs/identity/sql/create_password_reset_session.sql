insert into password_reset_sessions (user_id, secret_hash, email_code_hash)
select id, $2, $3
from users
where email_address = $1
returning id;
