select e.id, e.name
from exercises e
join auth_sessions s on s.user_id = e.user_id
where s.id = $1
  and (e.name, e.id) > ($2::text, $3::bigint)
order by e.name, e.id
limit $4::bigint;
