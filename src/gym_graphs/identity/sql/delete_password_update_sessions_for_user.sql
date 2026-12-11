delete from password_update_sessions p
using auth_sessions s
where p.auth_session_id = s.id and s.user_id = $1;
