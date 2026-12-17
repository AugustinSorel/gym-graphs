select st.id, st.repetitions, st.weight_in_g, st.done_at
from sets st
join exercises e on e.id = st.exercise_id
join auth_sessions s on s.user_id = e.user_id
where s.id = $1 and e.id = $2
order by st.done_at desc, st.id desc
limit $3::bigint;
