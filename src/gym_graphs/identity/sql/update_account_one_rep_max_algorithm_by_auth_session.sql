update users u
set one_rep_max_algorithm = $2
from auth_sessions s
where s.user_id = u.id and s.id = $1
returning u.id;
