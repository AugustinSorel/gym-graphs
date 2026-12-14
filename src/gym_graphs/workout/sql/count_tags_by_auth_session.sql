select count(*) as total_count
from tags t
join auth_sessions s on s.user_id = t.user_id
where s.id = $1;
