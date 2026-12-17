select count(*) as total_count
from exercises e
join auth_sessions s on s.user_id = e.user_id
where s.id = $1;
