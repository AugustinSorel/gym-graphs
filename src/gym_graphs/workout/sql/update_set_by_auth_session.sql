update sets st
set repetitions = $4, weight_in_g = $5, done_at = $6
from exercises e
join auth_sessions s on s.user_id = e.user_id
where s.id = $1 and e.id = $2 and st.id = $3 and st.exercise_id = e.id
returning st.id;
