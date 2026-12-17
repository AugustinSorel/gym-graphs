select e.id, e.name,
  (select count(*)::int from sets st where st.exercise_id = e.id) as set_count
from exercises e
join auth_sessions s on s.user_id = e.user_id
where s.id = $1 and e.id = $2;
