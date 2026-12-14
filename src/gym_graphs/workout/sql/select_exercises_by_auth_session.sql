select e.id, e.name
from exercises e
join auth_sessions s on s.user_id = e.user_id
where s.id = $1
order by e.name, e.id
limit $2::bigint;
