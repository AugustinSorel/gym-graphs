select u.id, u.name, u.password_hash
from users u
join auth_sessions s on s.user_id = u.id
where s.id = $1;
