insert into sets (exercise_id, repetitions, weight_in_g)
select e.id, input.repetitions, input.weight_in_g
from exercises e
join auth_sessions s on s.user_id = e.user_id
cross join unnest($3::integer[], $4::integer[]) with ordinality
  as input(repetitions, weight_in_g, position)
where s.id = $1 and e.id = $2
order by input.position
returning id;
