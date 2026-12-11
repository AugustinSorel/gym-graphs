select password_reset_sessions.*, users.email_address
from password_reset_sessions
join users on users.id = password_reset_sessions.user_id
where password_reset_sessions.id = $1
  and password_reset_sessions.created_at > statement_timestamp() - ($2::integer * interval '1 second');
