select t.id, t.name
from tags t
join auth_sessions s on s.user_id = t.user_id
where s.id = $1
  and (t.name, t.id) > ($2::text, $3::bigint)
order by t.name, t.id
limit $4::bigint;
