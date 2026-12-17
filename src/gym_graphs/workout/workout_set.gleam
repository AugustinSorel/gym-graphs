import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/result
import gleam/time/timestamp.{type Timestamp}
import gym_graphs/db
import gym_graphs/id.{type Id}
import gym_graphs/identity/session.{type AuthSession}
import gym_graphs/weight.{type Weight}
import gym_graphs/workout/exercise.{type Exercise}
import gym_graphs/workout/sql
import pog

pub type Set {
  Set(id: Id(Set), repetitions: Int, weight: Weight, done_at: Timestamp)
}

pub type Input {
  Input(repetitions: Int, weight: Weight)
}

pub type GetError {
  SetNotFound
  GetDbError(pog.QueryError)
}

pub fn get_for_session(
  db: pog.Connection,
  session_id: Id(AuthSession),
  exercise_id: Id(Exercise),
  set_id: Id(Set),
) -> Result(Set, GetError) {
  sql.select_set_by_auth_session(
    db,
    id.to_int(session_id),
    id.to_int(exercise_id),
    id.to_int(set_id),
  )
  |> result.map_error(GetDbError)
  |> result.map(db.extract_row)
  |> result.try(option.to_result(_, SetNotFound))
  |> result.map(fn(row) {
    Set(
      id.from_int(row.id),
      row.repetitions,
      weight.from_grams(row.weight_in_g),
      row.done_at,
    )
  })
}

pub type UpdateError {
  UpdateSetNotFound
  UpdateDbError(pog.QueryError)
}

pub fn update(
  db: pog.Connection,
  session_id: Id(AuthSession),
  exercise_id: Id(Exercise),
  set_id: Id(Set),
  input: Input,
  done_at: Timestamp,
) -> Result(Nil, UpdateError) {
  sql.update_set_by_auth_session(
    db,
    id.to_int(session_id),
    id.to_int(exercise_id),
    id.to_int(set_id),
    input.repetitions,
    weight.in_grams(input.weight),
    done_at,
  )
  |> result.map_error(UpdateDbError)
  |> result.map(db.extract_row)
  |> result.try(option.to_result(_, UpdateSetNotFound))
  |> result.replace(Nil)
}

pub type DeleteError {
  DeleteSetNotFound
  DeleteDbError(pog.QueryError)
}

pub fn delete(
  db: pog.Connection,
  session_id: Id(AuthSession),
  exercise_id: Id(Exercise),
  set_id: Id(Set),
) -> Result(Nil, DeleteError) {
  sql.delete_set_by_auth_session(
    db,
    id.to_int(session_id),
    id.to_int(exercise_id),
    id.to_int(set_id),
  )
  |> result.map_error(DeleteDbError)
  |> result.map(db.extract_row)
  |> result.try(option.to_result(_, DeleteSetNotFound))
  |> result.replace(Nil)
}

pub type CreateError {
  CreateExerciseNotFound
  CreateDbError(pog.QueryError)
}

pub fn create(
  db: pog.Connection,
  session_id: Id(AuthSession),
  exercise_id: Id(Exercise),
  inputs: List(Input),
) -> Result(Nil, CreateError) {
  use returned <- result.try(
    sql.create_sets_by_auth_session(
      db,
      id.to_int(session_id),
      id.to_int(exercise_id),
      list.map(inputs, fn(input) { input.repetitions }),
      list.map(inputs, fn(input) { weight.in_grams(input.weight) }),
    )
    |> result.map_error(CreateDbError),
  )
  case returned.rows {
    [] -> Error(CreateExerciseNotFound)
    _ -> Ok(Nil)
  }
}

pub type Cursor {
  Cursor(done_at: Timestamp, id: Id(Set))
}

pub type Page {
  Page(rows: List(Set), next_cursor: Option(Cursor))
}

const page_size = 10

pub fn for_session(
  db: pog.Connection,
  session_id: Id(AuthSession),
  exercise_id: Id(Exercise),
  cursor: Option(Cursor),
) -> Result(Page, pog.QueryError) {
  case cursor {
    None ->
      sql.select_sets_by_auth_session(
        db,
        id.to_int(session_id),
        id.to_int(exercise_id),
        page_size + 1,
      )
      |> result.map(fn(returned) {
        list.map(returned.rows, fn(row) {
          Set(
            id.from_int(row.id),
            row.repetitions,
            weight.from_grams(row.weight_in_g),
            row.done_at,
          )
        })
      })
    Some(Cursor(done_at, set_id)) ->
      sql.select_sets_after_cursor_by_auth_session(
        db,
        id.to_int(session_id),
        id.to_int(exercise_id),
        done_at,
        id.to_int(set_id),
        page_size + 1,
      )
      |> result.map(fn(returned) {
        list.map(returned.rows, fn(row) {
          Set(
            id.from_int(row.id),
            row.repetitions,
            weight.from_grams(row.weight_in_g),
            row.done_at,
          )
        })
      })
  }
  |> result.map(page)
}

pub fn page(rows: List(Set)) -> Page {
  let visible = list.take(rows, page_size)
  let next_cursor = case list.length(rows) > page_size {
    True ->
      visible
      |> list.last()
      |> result.map(fn(row) { Cursor(row.done_at, row.id) })
      |> option.from_result()
    False -> None
  }

  Page(visible, next_cursor)
}
