select
    coalesce(sum(st.weight_in_g::bigint * st.repetitions::bigint), 0)::bigint as total_volume_in_g,
    count(st.id) as total_sets,
    coalesce(sum(st.weight_in_g), 0)::bigint as total_weight_in_g,
    count(distinct st.exercise_id) as exercises_count
from auth_sessions s
left join exercises e on e.user_id = s.user_id
left join sets st
    on st.exercise_id = e.id
    -- done_at is a timestamp without time zone, stored in UTC.
   and st.done_at >= (current_timestamp at time zone 'UTC') - interval '30 days'
   and st.done_at <= (current_timestamp at time zone 'UTC')
where s.id = $1
group by s.id;
