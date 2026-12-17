//// This module contains the code to run the sql queries defined in
//// `./src/gym_graphs/workout/sql`.
//// > 🐿️ This module was generated automatically using v4.7.0 of
//// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
////

import gleam/dynamic/decode
import gleam/option.{type Option}
import gleam/time/timestamp.{type Timestamp}
import pog

/// A row you get from running the `count_exercises_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/count_exercises_by_auth_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type CountExercisesByAuthSessionRow {
  CountExercisesByAuthSessionRow(total_count: Int)
}

/// Runs the `count_exercises_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/count_exercises_by_auth_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn count_exercises_by_auth_session(
  db: pog.Connection,
  arg_1: Int,
) -> Result(pog.Returned(CountExercisesByAuthSessionRow), pog.QueryError) {
  let decoder = {
    use total_count <- decode.field(0, decode.int)
    decode.success(CountExercisesByAuthSessionRow(total_count:))
  }

  "select count(*) as total_count
from exercises e
join auth_sessions s on s.user_id = e.user_id
where s.id = $1;
"
  |> pog.query
  |> pog.parameter(pog.int(arg_1))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `count_tags_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/count_tags_by_auth_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type CountTagsByAuthSessionRow {
  CountTagsByAuthSessionRow(total_count: Int)
}

/// Runs the `count_tags_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/count_tags_by_auth_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn count_tags_by_auth_session(
  db: pog.Connection,
  arg_1: Int,
) -> Result(pog.Returned(CountTagsByAuthSessionRow), pog.QueryError) {
  let decoder = {
    use total_count <- decode.field(0, decode.int)
    decode.success(CountTagsByAuthSessionRow(total_count:))
  }

  "select count(*) as total_count
from tags t
join auth_sessions s on s.user_id = t.user_id
where s.id = $1;
"
  |> pog.query
  |> pog.parameter(pog.int(arg_1))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `create_exercise_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/create_exercise_by_auth_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type CreateExerciseByAuthSessionRow {
  CreateExerciseByAuthSessionRow(tags_valid: Bool, created: Bool)
}

/// Runs the `create_exercise_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/create_exercise_by_auth_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn create_exercise_by_auth_session(
  db: pog.Connection,
  id: Int,
  arg_2: String,
  arg_3: List(Int),
) -> Result(pog.Returned(CreateExerciseByAuthSessionRow), pog.QueryError) {
  let decoder = {
    use tags_valid <- decode.field(0, decode.bool)
    use created <- decode.field(1, decode.bool)
    decode.success(CreateExerciseByAuthSessionRow(tags_valid:, created:))
  }

  "with owner as (
    select user_id from auth_sessions where id = $1
),
selected_tags as (
    select t.id
    from tags t
    join owner o on o.user_id = t.user_id
    where t.id = any($3::integer[])
),
validation as (
    select not exists (
        select 1 from unnest($3::integer[]) as requested(id)
        where not exists (select 1 from selected_tags t where t.id = requested.id)
    ) as tags_valid
),
inserted as (
    insert into exercises (user_id, name)
    select o.user_id, $2 from owner o, validation v
    where v.tags_valid
    on conflict (user_id, name) do nothing
    returning id
),
associations as (
    insert into exercise_tags (exercise_id, tag_id)
    select e.id, t.id from inserted e, selected_tags t
)
select v.tags_valid, exists(select 1 from inserted) as created
from owner o, validation v;
"
  |> pog.query
  |> pog.parameter(pog.int(id))
  |> pog.parameter(pog.text(arg_2))
  |> pog.parameter(pog.array(fn(value) { pog.int(value) }, arg_3))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `create_sets_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/create_sets_by_auth_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type CreateSetsByAuthSessionRow {
  CreateSetsByAuthSessionRow(id: Int)
}

/// Runs the `create_sets_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/create_sets_by_auth_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn create_sets_by_auth_session(
  db: pog.Connection,
  s_id: Int,
  e_id: Int,
  arg_3: List(Int),
  arg_4: List(Int),
) -> Result(pog.Returned(CreateSetsByAuthSessionRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    decode.success(CreateSetsByAuthSessionRow(id:))
  }

  "insert into sets (exercise_id, repetitions, weight_in_g)
select e.id, input.repetitions, input.weight_in_g
from exercises e
join auth_sessions s on s.user_id = e.user_id
cross join unnest($3::integer[], $4::integer[]) with ordinality
  as input(repetitions, weight_in_g, position)
where s.id = $1 and e.id = $2
order by input.position
returning id;
"
  |> pog.query
  |> pog.parameter(pog.int(s_id))
  |> pog.parameter(pog.int(e_id))
  |> pog.parameter(pog.array(fn(value) { pog.int(value) }, arg_3))
  |> pog.parameter(pog.array(fn(value) { pog.int(value) }, arg_4))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `create_tag_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/create_tag_by_auth_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type CreateTagByAuthSessionRow {
  CreateTagByAuthSessionRow(created: Bool)
}

/// Runs the `create_tag_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/create_tag_by_auth_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn create_tag_by_auth_session(
  db: pog.Connection,
  id: Int,
  arg_2: String,
) -> Result(pog.Returned(CreateTagByAuthSessionRow), pog.QueryError) {
  let decoder = {
    use created <- decode.field(0, decode.bool)
    decode.success(CreateTagByAuthSessionRow(created:))
  }

  "with owner as (
    select user_id
    from auth_sessions
    where id = $1
),
inserted as (
    insert into tags (user_id, name)
    select user_id, $2
    from owner
    on conflict (user_id, name) do nothing
    returning id
)
select exists(select 1 from inserted) as created
from owner;
"
  |> pog.query
  |> pog.parameter(pog.int(id))
  |> pog.parameter(pog.text(arg_2))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `delete_exercise_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/delete_exercise_by_auth_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type DeleteExerciseByAuthSessionRow {
  DeleteExerciseByAuthSessionRow(id: Int)
}

/// Runs the `delete_exercise_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/delete_exercise_by_auth_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn delete_exercise_by_auth_session(
  db: pog.Connection,
  s_id: Int,
  e_id: Int,
) -> Result(pog.Returned(DeleteExerciseByAuthSessionRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    decode.success(DeleteExerciseByAuthSessionRow(id:))
  }

  "delete from exercises e
using auth_sessions s
where s.id = $1 and s.user_id = e.user_id and e.id = $2
returning e.id;
"
  |> pog.query
  |> pog.parameter(pog.int(s_id))
  |> pog.parameter(pog.int(e_id))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `delete_set_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/delete_set_by_auth_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type DeleteSetByAuthSessionRow {
  DeleteSetByAuthSessionRow(id: Int)
}

/// Runs the `delete_set_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/delete_set_by_auth_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn delete_set_by_auth_session(
  db: pog.Connection,
  s_id: Int,
  e_id: Int,
  st_id: Int,
) -> Result(pog.Returned(DeleteSetByAuthSessionRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    decode.success(DeleteSetByAuthSessionRow(id:))
  }

  "delete from sets st
using exercises e
join auth_sessions s on s.user_id = e.user_id
where s.id = $1 and e.id = $2 and st.id = $3 and st.exercise_id = e.id
returning st.id;
"
  |> pog.query
  |> pog.parameter(pog.int(s_id))
  |> pog.parameter(pog.int(e_id))
  |> pog.parameter(pog.int(st_id))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `delete_tag_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/delete_tag_by_auth_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type DeleteTagByAuthSessionRow {
  DeleteTagByAuthSessionRow(id: Int)
}

/// Runs the `delete_tag_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/delete_tag_by_auth_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn delete_tag_by_auth_session(
  db: pog.Connection,
  s_id: Int,
  t_id: Int,
) -> Result(pog.Returned(DeleteTagByAuthSessionRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    decode.success(DeleteTagByAuthSessionRow(id:))
  }

  "delete from tags t
using auth_sessions s
where s.id = $1 and s.user_id = t.user_id and t.id = $2
returning t.id;
"
  |> pog.query
  |> pog.parameter(pog.int(s_id))
  |> pog.parameter(pog.int(t_id))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `select_all_exercises_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/select_all_exercises_by_auth_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type SelectAllExercisesByAuthSessionRow {
  SelectAllExercisesByAuthSessionRow(id: Int, name: String)
}

/// Runs the `select_all_exercises_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/select_all_exercises_by_auth_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn select_all_exercises_by_auth_session(
  db: pog.Connection,
  s_id: Int,
) -> Result(pog.Returned(SelectAllExercisesByAuthSessionRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    use name <- decode.field(1, decode.string)
    decode.success(SelectAllExercisesByAuthSessionRow(id:, name:))
  }

  "select e.id, e.name
from exercises e
join auth_sessions s on s.user_id = e.user_id
where s.id = $1
order by e.name, e.id;
"
  |> pog.query
  |> pog.parameter(pog.int(s_id))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `select_all_tags_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/select_all_tags_by_auth_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type SelectAllTagsByAuthSessionRow {
  SelectAllTagsByAuthSessionRow(id: Int, name: String)
}

/// Runs the `select_all_tags_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/select_all_tags_by_auth_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn select_all_tags_by_auth_session(
  db: pog.Connection,
  s_id: Int,
) -> Result(pog.Returned(SelectAllTagsByAuthSessionRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    use name <- decode.field(1, decode.string)
    decode.success(SelectAllTagsByAuthSessionRow(id:, name:))
  }

  "select t.id, t.name
from tags t
join auth_sessions s on s.user_id = t.user_id
where s.id = $1
order by t.name, t.id;
"
  |> pog.query
  |> pog.parameter(pog.int(s_id))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `select_exercise_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/select_exercise_by_auth_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type SelectExerciseByAuthSessionRow {
  SelectExerciseByAuthSessionRow(id: Int, name: String, set_count: Int)
}

/// Runs the `select_exercise_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/select_exercise_by_auth_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn select_exercise_by_auth_session(
  db: pog.Connection,
  s_id: Int,
  arg_2: Int,
) -> Result(pog.Returned(SelectExerciseByAuthSessionRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    use name <- decode.field(1, decode.string)
    use set_count <- decode.field(2, decode.int)
    decode.success(SelectExerciseByAuthSessionRow(id:, name:, set_count:))
  }

  "select e.id, e.name,
  (select count(*)::int from sets st where st.exercise_id = e.id) as set_count
from exercises e
join auth_sessions s on s.user_id = e.user_id
where s.id = $1 and e.id = $2;
"
  |> pog.query
  |> pog.parameter(pog.int(s_id))
  |> pog.parameter(pog.int(arg_2))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `select_exercise_facts_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/select_exercise_facts_by_auth_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type SelectExerciseFactsByAuthSessionRow {
  SelectExerciseFactsByAuthSessionRow(
    repetitions: Int,
    weight_in_g: Int,
    total_sessions: Int,
    average_repetitions: Float,
  )
}

/// Runs the `select_exercise_facts_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/select_exercise_facts_by_auth_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn select_exercise_facts_by_auth_session(
  db: pog.Connection,
  s_id: Int,
  e_id: Int,
) -> Result(pog.Returned(SelectExerciseFactsByAuthSessionRow), pog.QueryError) {
  let decoder = {
    use repetitions <- decode.field(0, decode.int)
    use weight_in_g <- decode.field(1, decode.int)
    use total_sessions <- decode.field(2, decode.int)
    use average_repetitions <- decode.field(3, decode.float)
    decode.success(SelectExerciseFactsByAuthSessionRow(
      repetitions:,
      weight_in_g:,
      total_sessions:,
      average_repetitions:,
    ))
  }

  "with exercise_sets as (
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
"
  |> pog.query
  |> pog.parameter(pog.int(s_id))
  |> pog.parameter(pog.int(e_id))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `select_exercise_for_tag_update_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/select_exercise_for_tag_update_by_auth_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type SelectExerciseForTagUpdateByAuthSessionRow {
  SelectExerciseForTagUpdateByAuthSessionRow(id: Int)
}

/// Runs the `select_exercise_for_tag_update_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/select_exercise_for_tag_update_by_auth_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn select_exercise_for_tag_update_by_auth_session(
  db: pog.Connection,
  s_id: Int,
  e_id: Int,
) -> Result(
  pog.Returned(SelectExerciseForTagUpdateByAuthSessionRow),
  pog.QueryError,
) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    decode.success(SelectExerciseForTagUpdateByAuthSessionRow(id:))
  }

  "select e.id
from exercises e
join auth_sessions s on s.user_id = e.user_id
where s.id = $1 and e.id = $2
for update of e;
"
  |> pog.query
  |> pog.parameter(pog.int(s_id))
  |> pog.parameter(pog.int(e_id))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `select_exercise_graph_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/select_exercise_graph_by_auth_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type SelectExerciseGraphByAuthSessionRow {
  SelectExerciseGraphByAuthSessionRow(
    done_at: Timestamp,
    repetitions: Int,
    weight_in_g: Int,
  )
}

/// Runs the `select_exercise_graph_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/select_exercise_graph_by_auth_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn select_exercise_graph_by_auth_session(
  db: pog.Connection,
  s_id: Int,
  e_id: Int,
) -> Result(pog.Returned(SelectExerciseGraphByAuthSessionRow), pog.QueryError) {
  let decoder = {
    use done_at <- decode.field(0, pog.timestamp_decoder())
    use repetitions <- decode.field(1, decode.int)
    use weight_in_g <- decode.field(2, decode.int)
    decode.success(SelectExerciseGraphByAuthSessionRow(
      done_at:,
      repetitions:,
      weight_in_g:,
    ))
  }

  "select st.done_at, st.repetitions, max(st.weight_in_g)::int as weight_in_g
from sets st
join exercises e on e.id = st.exercise_id
join auth_sessions s on s.user_id = e.user_id
where s.id = $1 and e.id = $2
group by st.done_at, st.repetitions
order by st.done_at, st.repetitions;
"
  |> pog.query
  |> pog.parameter(pog.int(s_id))
  |> pog.parameter(pog.int(e_id))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `select_exercise_tags_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/select_exercise_tags_by_auth_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type SelectExerciseTagsByAuthSessionRow {
  SelectExerciseTagsByAuthSessionRow(tag_id: Int)
}

/// Runs the `select_exercise_tags_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/select_exercise_tags_by_auth_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn select_exercise_tags_by_auth_session(
  db: pog.Connection,
  s_id: Int,
  e_id: Int,
) -> Result(pog.Returned(SelectExerciseTagsByAuthSessionRow), pog.QueryError) {
  let decoder = {
    use tag_id <- decode.field(0, decode.int)
    decode.success(SelectExerciseTagsByAuthSessionRow(tag_id:))
  }

  "select et.tag_id
from exercise_tags et
join exercises e on e.id = et.exercise_id
join auth_sessions s on s.user_id = e.user_id
where s.id = $1 and e.id = $2
order by et.tag_id;
"
  |> pog.query
  |> pog.parameter(pog.int(s_id))
  |> pog.parameter(pog.int(e_id))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `select_exercises_after_cursor_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/select_exercises_after_cursor_by_auth_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type SelectExercisesAfterCursorByAuthSessionRow {
  SelectExercisesAfterCursorByAuthSessionRow(
    id: Int,
    name: String,
    latest_weight_in_g: Option(Int),
    latest_repetitions: Option(Int),
    previous_weight_in_g: Option(Int),
    previous_repetitions: Option(Int),
    set_count: Int,
    latest_done_at: Option(Timestamp),
  )
}

/// Runs the `select_exercises_after_cursor_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/select_exercises_after_cursor_by_auth_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn select_exercises_after_cursor_by_auth_session(
  db: pog.Connection,
  s_id: Int,
  arg_2: String,
  arg_3: Int,
  arg_4: Int,
  arg_5: List(Int),
) -> Result(
  pog.Returned(SelectExercisesAfterCursorByAuthSessionRow),
  pog.QueryError,
) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    use name <- decode.field(1, decode.string)
    use latest_weight_in_g <- decode.field(2, decode.optional(decode.int))
    use latest_repetitions <- decode.field(3, decode.optional(decode.int))
    use previous_weight_in_g <- decode.field(4, decode.optional(decode.int))
    use previous_repetitions <- decode.field(5, decode.optional(decode.int))
    use set_count <- decode.field(6, decode.int)
    use latest_done_at <- decode.field(
      7,
      decode.optional(pog.timestamp_decoder()),
    )
    decode.success(SelectExercisesAfterCursorByAuthSessionRow(
      id:,
      name:,
      latest_weight_in_g:,
      latest_repetitions:,
      previous_weight_in_g:,
      previous_repetitions:,
      set_count:,
      latest_done_at:,
    ))
  }

  "select e.id, e.name,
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
"
  |> pog.query
  |> pog.parameter(pog.int(s_id))
  |> pog.parameter(pog.text(arg_2))
  |> pog.parameter(pog.int(arg_3))
  |> pog.parameter(pog.int(arg_4))
  |> pog.parameter(pog.array(fn(value) { pog.int(value) }, arg_5))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `select_exercises_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/select_exercises_by_auth_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type SelectExercisesByAuthSessionRow {
  SelectExercisesByAuthSessionRow(
    id: Int,
    name: String,
    latest_weight_in_g: Option(Int),
    latest_repetitions: Option(Int),
    previous_weight_in_g: Option(Int),
    previous_repetitions: Option(Int),
    set_count: Int,
    latest_done_at: Option(Timestamp),
  )
}

/// Runs the `select_exercises_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/select_exercises_by_auth_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn select_exercises_by_auth_session(
  db: pog.Connection,
  s_id: Int,
  arg_2: Int,
  arg_3: List(Int),
) -> Result(pog.Returned(SelectExercisesByAuthSessionRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    use name <- decode.field(1, decode.string)
    use latest_weight_in_g <- decode.field(2, decode.optional(decode.int))
    use latest_repetitions <- decode.field(3, decode.optional(decode.int))
    use previous_weight_in_g <- decode.field(4, decode.optional(decode.int))
    use previous_repetitions <- decode.field(5, decode.optional(decode.int))
    use set_count <- decode.field(6, decode.int)
    use latest_done_at <- decode.field(
      7,
      decode.optional(pog.timestamp_decoder()),
    )
    decode.success(SelectExercisesByAuthSessionRow(
      id:,
      name:,
      latest_weight_in_g:,
      latest_repetitions:,
      previous_weight_in_g:,
      previous_repetitions:,
      set_count:,
      latest_done_at:,
    ))
  }

  "select e.id, e.name,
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
  and (
    cardinality($3::integer[]) = 0
    or exists (
      select 1
      from exercise_tags et
      join tags t on t.id = et.tag_id and t.user_id = e.user_id
      where et.exercise_id = e.id and et.tag_id = any($3::integer[])
    )
  )
order by e.name, e.id
limit $2::bigint;
"
  |> pog.query
  |> pog.parameter(pog.int(s_id))
  |> pog.parameter(pog.int(arg_2))
  |> pog.parameter(pog.array(fn(value) { pog.int(value) }, arg_3))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `select_set_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/select_set_by_auth_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type SelectSetByAuthSessionRow {
  SelectSetByAuthSessionRow(
    id: Int,
    repetitions: Int,
    weight_in_g: Int,
    done_at: Timestamp,
  )
}

/// Runs the `select_set_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/select_set_by_auth_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn select_set_by_auth_session(
  db: pog.Connection,
  s_id: Int,
  e_id: Int,
  arg_3: Int,
) -> Result(pog.Returned(SelectSetByAuthSessionRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    use repetitions <- decode.field(1, decode.int)
    use weight_in_g <- decode.field(2, decode.int)
    use done_at <- decode.field(3, pog.timestamp_decoder())
    decode.success(SelectSetByAuthSessionRow(
      id:,
      repetitions:,
      weight_in_g:,
      done_at:,
    ))
  }

  "select st.id, st.repetitions, st.weight_in_g, st.done_at
from sets st
join exercises e on e.id = st.exercise_id
join auth_sessions s on s.user_id = e.user_id
where s.id = $1 and e.id = $2 and st.id = $3;
"
  |> pog.query
  |> pog.parameter(pog.int(s_id))
  |> pog.parameter(pog.int(e_id))
  |> pog.parameter(pog.int(arg_3))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `select_sets_after_cursor_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/select_sets_after_cursor_by_auth_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type SelectSetsAfterCursorByAuthSessionRow {
  SelectSetsAfterCursorByAuthSessionRow(
    id: Int,
    repetitions: Int,
    weight_in_g: Int,
    done_at: Timestamp,
  )
}

/// Runs the `select_sets_after_cursor_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/select_sets_after_cursor_by_auth_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn select_sets_after_cursor_by_auth_session(
  db: pog.Connection,
  s_id: Int,
  e_id: Int,
  arg_3: Timestamp,
  arg_4: Int,
  arg_5: Int,
) -> Result(pog.Returned(SelectSetsAfterCursorByAuthSessionRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    use repetitions <- decode.field(1, decode.int)
    use weight_in_g <- decode.field(2, decode.int)
    use done_at <- decode.field(3, pog.timestamp_decoder())
    decode.success(SelectSetsAfterCursorByAuthSessionRow(
      id:,
      repetitions:,
      weight_in_g:,
      done_at:,
    ))
  }

  "select st.id, st.repetitions, st.weight_in_g, st.done_at
from sets st
join exercises e on e.id = st.exercise_id
join auth_sessions s on s.user_id = e.user_id
where s.id = $1 and e.id = $2
  and (st.done_at, st.id) < ($3::timestamp, $4::integer)
order by st.done_at desc, st.id desc
limit $5::bigint;
"
  |> pog.query
  |> pog.parameter(pog.int(s_id))
  |> pog.parameter(pog.int(e_id))
  |> pog.parameter(pog.timestamp(arg_3))
  |> pog.parameter(pog.int(arg_4))
  |> pog.parameter(pog.int(arg_5))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `select_sets_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/select_sets_by_auth_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type SelectSetsByAuthSessionRow {
  SelectSetsByAuthSessionRow(
    id: Int,
    repetitions: Int,
    weight_in_g: Int,
    done_at: Timestamp,
  )
}

/// Runs the `select_sets_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/select_sets_by_auth_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn select_sets_by_auth_session(
  db: pog.Connection,
  s_id: Int,
  e_id: Int,
  arg_3: Int,
) -> Result(pog.Returned(SelectSetsByAuthSessionRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    use repetitions <- decode.field(1, decode.int)
    use weight_in_g <- decode.field(2, decode.int)
    use done_at <- decode.field(3, pog.timestamp_decoder())
    decode.success(SelectSetsByAuthSessionRow(
      id:,
      repetitions:,
      weight_in_g:,
      done_at:,
    ))
  }

  "select st.id, st.repetitions, st.weight_in_g, st.done_at
from sets st
join exercises e on e.id = st.exercise_id
join auth_sessions s on s.user_id = e.user_id
where s.id = $1 and e.id = $2
order by st.done_at desc, st.id desc
limit $3::bigint;
"
  |> pog.query
  |> pog.parameter(pog.int(s_id))
  |> pog.parameter(pog.int(e_id))
  |> pog.parameter(pog.int(arg_3))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `select_stats_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/select_stats_by_auth_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type SelectStatsByAuthSessionRow {
  SelectStatsByAuthSessionRow(
    total_volume_in_g: Int,
    total_sets: Int,
    total_weight_in_g: Int,
    exercises_count: Int,
  )
}

/// Runs the `select_stats_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/select_stats_by_auth_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn select_stats_by_auth_session(
  db: pog.Connection,
  s_id: Int,
) -> Result(pog.Returned(SelectStatsByAuthSessionRow), pog.QueryError) {
  let decoder = {
    use total_volume_in_g <- decode.field(0, decode.int)
    use total_sets <- decode.field(1, decode.int)
    use total_weight_in_g <- decode.field(2, decode.int)
    use exercises_count <- decode.field(3, decode.int)
    decode.success(SelectStatsByAuthSessionRow(
      total_volume_in_g:,
      total_sets:,
      total_weight_in_g:,
      exercises_count:,
    ))
  }

  "select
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
"
  |> pog.query
  |> pog.parameter(pog.int(s_id))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `select_tag_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/select_tag_by_auth_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type SelectTagByAuthSessionRow {
  SelectTagByAuthSessionRow(id: Int, name: String)
}

/// Runs the `select_tag_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/select_tag_by_auth_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn select_tag_by_auth_session(
  db: pog.Connection,
  s_id: Int,
  arg_2: Int,
) -> Result(pog.Returned(SelectTagByAuthSessionRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    use name <- decode.field(1, decode.string)
    decode.success(SelectTagByAuthSessionRow(id:, name:))
  }

  "select t.id, t.name
from tags t
join auth_sessions s on s.user_id = t.user_id
where s.id = $1 and t.id = $2;
"
  |> pog.query
  |> pog.parameter(pog.int(s_id))
  |> pog.parameter(pog.int(arg_2))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `select_tags_after_cursor_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/select_tags_after_cursor_by_auth_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type SelectTagsAfterCursorByAuthSessionRow {
  SelectTagsAfterCursorByAuthSessionRow(id: Int, name: String)
}

/// Runs the `select_tags_after_cursor_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/select_tags_after_cursor_by_auth_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn select_tags_after_cursor_by_auth_session(
  db: pog.Connection,
  s_id: Int,
  arg_2: String,
  arg_3: Int,
  arg_4: Int,
) -> Result(pog.Returned(SelectTagsAfterCursorByAuthSessionRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    use name <- decode.field(1, decode.string)
    decode.success(SelectTagsAfterCursorByAuthSessionRow(id:, name:))
  }

  "select t.id, t.name
from tags t
join auth_sessions s on s.user_id = t.user_id
where s.id = $1
  and (t.name, t.id) > ($2::text, $3::bigint)
order by t.name, t.id
limit $4::bigint;
"
  |> pog.query
  |> pog.parameter(pog.int(s_id))
  |> pog.parameter(pog.text(arg_2))
  |> pog.parameter(pog.int(arg_3))
  |> pog.parameter(pog.int(arg_4))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `select_tags_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/select_tags_by_auth_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type SelectTagsByAuthSessionRow {
  SelectTagsByAuthSessionRow(id: Int, name: String)
}

/// Runs the `select_tags_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/select_tags_by_auth_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn select_tags_by_auth_session(
  db: pog.Connection,
  s_id: Int,
  arg_2: Int,
) -> Result(pog.Returned(SelectTagsByAuthSessionRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    use name <- decode.field(1, decode.string)
    decode.success(SelectTagsByAuthSessionRow(id:, name:))
  }

  "select t.id, t.name
from tags t
join auth_sessions s on s.user_id = t.user_id
where s.id = $1
order by t.name, t.id
limit $2::bigint;
"
  |> pog.query
  |> pog.parameter(pog.int(s_id))
  |> pog.parameter(pog.int(arg_2))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `update_exercise_name_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/update_exercise_name_by_auth_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type UpdateExerciseNameByAuthSessionRow {
  UpdateExerciseNameByAuthSessionRow(id: Int)
}

/// Runs the `update_exercise_name_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/update_exercise_name_by_auth_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn update_exercise_name_by_auth_session(
  db: pog.Connection,
  s_id: Int,
  e_id: Int,
  name: String,
) -> Result(pog.Returned(UpdateExerciseNameByAuthSessionRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    decode.success(UpdateExerciseNameByAuthSessionRow(id:))
  }

  "update exercises e
set name = $3
from auth_sessions s
where s.id = $1 and s.user_id = e.user_id and e.id = $2
returning e.id;
"
  |> pog.query
  |> pog.parameter(pog.int(s_id))
  |> pog.parameter(pog.int(e_id))
  |> pog.parameter(pog.text(name))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `update_exercise_tags_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/update_exercise_tags_by_auth_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type UpdateExerciseTagsByAuthSessionRow {
  UpdateExerciseTagsByAuthSessionRow(tags_valid: Bool)
}

/// Runs the `update_exercise_tags_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/update_exercise_tags_by_auth_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn update_exercise_tags_by_auth_session(
  db: pog.Connection,
  s_id: Int,
  e_id: Int,
  arg_3: List(Int),
) -> Result(pog.Returned(UpdateExerciseTagsByAuthSessionRow), pog.QueryError) {
  let decoder = {
    use tags_valid <- decode.field(0, decode.bool)
    decode.success(UpdateExerciseTagsByAuthSessionRow(tags_valid:))
  }

  "with owned_exercise as (
    select e.id, e.user_id
    from exercises e
    join auth_sessions s on s.user_id = e.user_id
    where s.id = $1 and e.id = $2
),
selected_tags as (
    select t.id
    from tags t
    join owned_exercise e on e.user_id = t.user_id
    where t.id = any($3::integer[])
),
validation as (
    select not exists (
        select 1 from unnest($3::integer[]) as requested(id)
        where not exists (select 1 from selected_tags t where t.id = requested.id)
    ) as tags_valid
),
removed as (
    delete from exercise_tags et
    using owned_exercise e, validation v
    where et.exercise_id = e.id and v.tags_valid
        and not (et.tag_id = any($3::integer[]))
),
inserted as (
    insert into exercise_tags (exercise_id, tag_id)
    select e.id, t.id from owned_exercise e, selected_tags t, validation v
    where v.tags_valid
    on conflict (exercise_id, tag_id) do nothing
)
select v.tags_valid from owned_exercise e, validation v;
"
  |> pog.query
  |> pog.parameter(pog.int(s_id))
  |> pog.parameter(pog.int(e_id))
  |> pog.parameter(pog.array(fn(value) { pog.int(value) }, arg_3))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `update_set_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/update_set_by_auth_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type UpdateSetByAuthSessionRow {
  UpdateSetByAuthSessionRow(id: Int)
}

/// Runs the `update_set_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/update_set_by_auth_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn update_set_by_auth_session(
  db: pog.Connection,
  s_id: Int,
  e_id: Int,
  st_id: Int,
  arg_4: Int,
  arg_5: Int,
  done_at: Timestamp,
) -> Result(pog.Returned(UpdateSetByAuthSessionRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    decode.success(UpdateSetByAuthSessionRow(id:))
  }

  "update sets st
set repetitions = $4, weight_in_g = $5, done_at = $6
from exercises e
join auth_sessions s on s.user_id = e.user_id
where s.id = $1 and e.id = $2 and st.id = $3 and st.exercise_id = e.id
returning st.id;
"
  |> pog.query
  |> pog.parameter(pog.int(s_id))
  |> pog.parameter(pog.int(e_id))
  |> pog.parameter(pog.int(st_id))
  |> pog.parameter(pog.int(arg_4))
  |> pog.parameter(pog.int(arg_5))
  |> pog.parameter(pog.timestamp(done_at))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `update_tag_name_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/update_tag_name_by_auth_session.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type UpdateTagNameByAuthSessionRow {
  UpdateTagNameByAuthSessionRow(id: Int)
}

/// Runs the `update_tag_name_by_auth_session` query
/// defined in `./src/gym_graphs/workout/sql/update_tag_name_by_auth_session.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn update_tag_name_by_auth_session(
  db: pog.Connection,
  s_id: Int,
  t_id: Int,
  name: String,
) -> Result(pog.Returned(UpdateTagNameByAuthSessionRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    decode.success(UpdateTagNameByAuthSessionRow(id:))
  }

  "update tags t
set name = $3
from auth_sessions s
where s.id = $1 and s.user_id = t.user_id and t.id = $2
returning t.id;
"
  |> pog.query
  |> pog.parameter(pog.int(s_id))
  |> pog.parameter(pog.int(t_id))
  |> pog.parameter(pog.text(name))
  |> pog.returning(decoder)
  |> pog.execute(db)
}
