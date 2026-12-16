select st.done_at, st.repetitions, max(st.weight_in_g)::int as weight_in_g
from sets st
join exercises e on e.id = st.exercise_id
join auth_sessions s on s.user_id = e.user_id
where s.id = $1 and e.id = $2
group by st.done_at, st.repetitions
order by st.done_at, st.repetitions;
