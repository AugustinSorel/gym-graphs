update exercises e
set name = $3
from auth_sessions s
where s.id = $1 and s.user_id = e.user_id and e.id = $2
returning e.id;
