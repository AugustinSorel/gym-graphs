import gleam/list
import gleam/option
import gleam/result
import gym_graphs/db
import gym_graphs/id.{type Id}
import gym_graphs/identity/session.{type AuthSession}
import gym_graphs/workout/sql
import gym_graphs/workout/tag.{type Tag}
import pog

pub type Exercise {
  Exercise(id: Id(Exercise), name: String)
}

pub fn all_for_session(
  db: pog.Connection,
  session_id: Id(AuthSession),
) -> Result(List(Exercise), pog.QueryError) {
  sql.select_all_exercises_by_auth_session(db, id.to_int(session_id))
  |> result.map(fn(returned) {
    list.map(returned.rows, fn(row) { Exercise(id.from_int(row.id), row.name) })
  })
}

pub fn count_for_session(
  db: pog.Connection,
  session_id: Id(AuthSession),
) -> Result(Int, pog.QueryError) {
  sql.count_exercises_by_auth_session(db, id.to_int(session_id))
  |> result.map(db.assert_row)
  |> result.map(fn(row) { row.total_count })
}

pub type CreateExerciseError {
  CreateExerciseSessionNotFound
  ExerciseNameAlreadyExists
  InvalidExerciseTags
  CreateExerciseDbError(pog.QueryError)
}

pub fn create(
  db: pog.Connection,
  session_id: Id(AuthSession),
  name: String,
  tag_ids: List(Id(Tag)),
) -> Result(Nil, CreateExerciseError) {
  use row <- result.try(
    sql.create_exercise_by_auth_session(
      db,
      id.to_int(session_id),
      name,
      list.map(tag_ids, id.to_int),
    )
    |> result.map_error(CreateExerciseDbError)
    |> result.map(db.extract_row)
    |> result.try(option.to_result(_, CreateExerciseSessionNotFound)),
  )

  case row.tags_valid, row.created {
    False, _ -> Error(InvalidExerciseTags)
    True, False -> Error(ExerciseNameAlreadyExists)
    True, True -> Ok(Nil)
  }
}
