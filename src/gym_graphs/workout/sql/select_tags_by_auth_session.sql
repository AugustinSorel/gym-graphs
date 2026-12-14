select t.id, t.name
from tags t
join auth_sessions s on s.user_id = t.user_id
where s.id = $1
order by t.name, t.id
limit $2::bigint;
