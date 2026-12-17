select et.tag_id
from exercise_tags et
join exercises e on e.id = et.exercise_id
join auth_sessions s on s.user_id = e.user_id
where s.id = $1 and e.id = $2
order by et.tag_id;
