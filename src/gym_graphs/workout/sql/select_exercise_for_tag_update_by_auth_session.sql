select e.id
from exercises e
join auth_sessions s on s.user_id = e.user_id
where s.id = $1 and e.id = $2
for update of e;
