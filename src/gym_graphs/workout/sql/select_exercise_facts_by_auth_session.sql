with exercise_sets as (
  select st.weight_in_g, st.repetitions, st.done_at
  from sets st
  join exercises e on e.id = st.exercise_id
  join auth_sessions s on s.user_id = e.user_id
  where s.id = $1 and e.id = $2
)
-- For fixed repetitions, every supported 1RM formula increases with weight.
select repetitions, max(weight_in_g)::int as weight_in_g,
  (select count(distinct done_at::date)::int from exercise_sets) as total_sessions,
  (select avg(repetitions)::float8 from exercise_sets) as average_repetitions
from exercise_sets
group by repetitions
order by repetitions;
