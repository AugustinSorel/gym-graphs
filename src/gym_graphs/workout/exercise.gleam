import gleam/list
import gleam/option
import gleam/result
import gleam/time/timestamp.{type Timestamp}
import gym_graphs/db
import gym_graphs/id.{type Id}
import gym_graphs/identity/session.{type AuthSession}
import gym_graphs/weight.{type Weight}
import gym_graphs/workout/sql
import gym_graphs/workout/tag.{type Tag}
import pog

pub type Exercise {
  Exercise(id: Id(Exercise), name: String)
}

pub type Details {
  Details(exercise: Exercise, set_count: Int)
}

pub type GetExerciseError {
  ExerciseNotFound
  GetExerciseDbError(pog.QueryError)
}

pub fn get_for_session(
  db: pog.Connection,
  session_id: Id(AuthSession),
  exercise_id: Id(Exercise),
) -> Result(Details, GetExerciseError) {
  sql.select_exercise_by_auth_session(
    db,
    id.to_int(session_id),
    id.to_int(exercise_id),
  )
  |> result.map_error(GetExerciseDbError)
  |> result.map(db.extract_row)
  |> result.try(option.to_result(_, ExerciseNotFound))
  |> result.map(fn(row) {
    Details(Exercise(id.from_int(row.id), row.name), row.set_count)
  })
}

pub type Cursor {
  Cursor(name: String, id: Id(Exercise))
}

pub type SetPerformance {
  SetPerformance(weight: Weight, repetitions: Int)
}

pub type Summary {
  Summary(
    id: Id(Exercise),
    name: String,
    latest_set: option.Option(SetPerformance),
    previous_set: option.Option(SetPerformance),
    set_count: Int,
    latest_done_at: option.Option(Timestamp),
  )
}

pub type Page {
  Page(
    rows: List(Summary),
    next_cursor: option.Option(Cursor),
    filter_tag_ids: List(Int),
  )
}

const page_size = 10

pub fn for_session(
  db: pog.Connection,
  session_id: Id(AuthSession),
  cursor: option.Option(Cursor),
  filter_tag_ids: List(Int),
) -> Result(Page, pog.QueryError) {
  use exercises <- result.try(case cursor {
    option.None ->
      sql.select_exercises_by_auth_session(
        db,
        id.to_int(session_id),
        page_size + 1,
        filter_tag_ids,
      )
      |> result.map(fn(returned) {
        list.map(returned.rows, fn(row) {
          Summary(
            id.from_int(row.id),
            row.name,
            performance(row.latest_weight_in_g, row.latest_repetitions),
            performance(row.previous_weight_in_g, row.previous_repetitions),
            row.set_count,
            row.latest_done_at,
          )
        })
      })
    option.Some(Cursor(name, exercise_id)) ->
      sql.select_exercises_after_cursor_by_auth_session(
        db,
        id.to_int(session_id),
        name,
        id.to_int(exercise_id),
        page_size + 1,
        filter_tag_ids,
      )
      |> result.map(fn(returned) {
        list.map(returned.rows, fn(row) {
          Summary(
            id.from_int(row.id),
            row.name,
            performance(row.latest_weight_in_g, row.latest_repetitions),
            performance(row.previous_weight_in_g, row.previous_repetitions),
            row.set_count,
            row.latest_done_at,
          )
        })
      })
  })

  let rows = list.take(exercises, page_size)

  let next_cursor = case list.length(exercises) > page_size {
    True ->
      rows
      |> list.last()
      |> result.map(fn(row) { Cursor(row.name, row.id) })
      |> option.from_result()
    False -> option.None
  }

  Ok(Page(rows, next_cursor, filter_tag_ids))
}

fn performance(grams: option.Option(Int), reps: option.Option(Int)) {
  case grams, reps {
    option.Some(grams), option.Some(reps) ->
      option.Some(SetPerformance(weight.from_grams(grams), reps))
    _, _ -> option.None
  }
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
