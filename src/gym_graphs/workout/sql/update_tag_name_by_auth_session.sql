update tags t
set name = $3
from auth_sessions s
where s.id = $1 and s.user_id = t.user_id and t.id = $2
returning t.id;
