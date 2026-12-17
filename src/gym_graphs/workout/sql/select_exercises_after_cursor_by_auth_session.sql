select e.id, e.name,
  summary.latest_weight_in_g, summary.latest_repetitions,
  summary.previous_weight_in_g, summary.previous_repetitions,
  coalesce(summary.set_count, 0)::int as set_count,
  summary.latest_done_at
from exercises e
join auth_sessions s on s.user_id = e.user_id
left join lateral (
  select st.weight_in_g as latest_weight_in_g,
    st.repetitions as latest_repetitions,
    st.done_at as latest_done_at,
    lead(st.weight_in_g) over recency as previous_weight_in_g,
    lead(st.repetitions) over recency as previous_repetitions,
    count(*) over ()::int as set_count
  from sets st
  where st.exercise_id = e.id
  window recency as (order by st.done_at desc, st.id desc)
  order by st.done_at desc, st.id desc
  limit 1
) summary on true
where s.id = $1
  and (e.name, e.id) > ($2::text, $3::bigint)
  and (
    cardinality($5::integer[]) = 0
    or exists (
      select 1
      from exercise_tags et
      join tags t on t.id = et.tag_id and t.user_id = e.user_id
      where et.exercise_id = e.id and et.tag_id = any($5::integer[])
    )
  )
order by e.name, e.id
limit $4::bigint;
