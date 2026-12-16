import gleam/float
import gleam/int
import gleam/list
import gleam/option
import gleam/result
import gleam/time/calendar
import gleam/time/timestamp.{type Timestamp}
import gym_graphs/db
import gym_graphs/id.{type Id}
import gym_graphs/identity/account.{type OneRepMaxAlgorithm}
import gym_graphs/identity/session.{type AuthSession}
import gym_graphs/weight.{type Weight}
import gym_graphs/workout/one_rep_max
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

pub type RenameExerciseError {
  RenameExerciseNotFound
  RenameExerciseNameAlreadyExists
  RenameExerciseDbError(pog.QueryError)
}

pub type DeleteExerciseError {
  DeleteExerciseNotFound
  DeleteExerciseDbError(pog.QueryError)
}

pub fn delete(
  db: pog.Connection,
  session_id: Id(AuthSession),
  exercise_id: Id(Exercise),
) -> Result(Nil, DeleteExerciseError) {
  sql.delete_exercise_by_auth_session(
    db,
    id.to_int(session_id),
    id.to_int(exercise_id),
  )
  |> result.map_error(DeleteExerciseDbError)
  |> result.map(db.extract_row)
  |> result.try(option.to_result(_, DeleteExerciseNotFound))
  |> result.replace(Nil)
}

pub fn rename(
  db: pog.Connection,
  session_id: Id(AuthSession),
  exercise_id: Id(Exercise),
  name: String,
) -> Result(Nil, RenameExerciseError) {
  sql.update_exercise_name_by_auth_session(
    db,
    id.to_int(session_id),
    id.to_int(exercise_id),
    name,
  )
  |> result.map_error(fn(error) {
    case error {
      pog.ConstraintViolated(constraint: "exercises_user_id_name_key", ..) ->
        RenameExerciseNameAlreadyExists
      _ -> RenameExerciseDbError(error)
    }
  })
  |> result.map(db.extract_row)
  |> result.try(option.to_result(_, RenameExerciseNotFound))
  |> result.replace(Nil)
}

pub type SetPerformance {
  SetPerformance(weight: Weight, repetitions: Int)
}

pub type Facts {
  Facts(
    total_sessions: Int,
    average_repetitions: Float,
    best_one_rep_max: option.Option(Weight),
    best_set: option.Option(SetPerformance),
  )
}

pub fn facts_for_session(
  db: pog.Connection,
  session_id: Id(AuthSession),
  exercise_id: Id(Exercise),
  algorithm: OneRepMaxAlgorithm,
) -> Result(Facts, pog.QueryError) {
  use returned <- result.try({
    sql.select_exercise_facts_by_auth_session(
      db,
      id.to_int(session_id),
      id.to_int(exercise_id),
    )
  })

  let empty = Facts(0, 0.0, option.None, option.None)

  Ok(
    list.fold(returned.rows, empty, fn(facts, row) {
      let best_one_rep_max =
        one_rep_max.calculate(row.weight_in_g, row.repetitions, algorithm)
        |> result.map(float.round)
        |> result.map(fn(estimate) {
          case estimate <= 0 {
            True -> facts.best_one_rep_max
            False -> {
              let current =
                facts.best_one_rep_max
                |> option.map(weight.in_grams)
                |> option.unwrap(estimate)

              int.max(current, estimate)
              |> weight.from_grams()
              |> option.Some()
            }
          }
        })
        |> result.unwrap(facts.best_one_rep_max)

      let candidate =
        SetPerformance(weight.from_grams(row.weight_in_g), row.repetitions)

      let best_set = case facts.best_set {
        option.None -> option.Some(candidate)
        option.Some(best) ->
          case row.weight_in_g >= weight.in_grams(best.weight) {
            True -> option.Some(candidate)
            False -> option.Some(best)
          }
      }

      Facts(
        row.total_sessions,
        row.average_repetitions,
        best_one_rep_max,
        best_set,
      )
    }),
  )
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

pub type GraphPoint {
  GraphPoint(date: Timestamp, one_rep_max: Weight)
}

pub fn graph_for_session(
  db: pog.Connection,
  session_id: Id(AuthSession),
  exercise_id: Id(Exercise),
  algorithm: OneRepMaxAlgorithm,
) -> Result(List(GraphPoint), pog.QueryError) {
  sql.select_exercise_graph_by_auth_session(
    db,
    id.to_int(session_id),
    id.to_int(exercise_id),
  )
  |> result.map(fn(returned) { graph_points(returned.rows, algorithm) })
}

pub fn graph_points(
  rows: List(sql.SelectExerciseGraphByAuthSessionRow),
  algorithm: OneRepMaxAlgorithm,
) -> List(GraphPoint) {
  rows
  |> list.fold([], fn(points, row) {
    case one_rep_max.calculate(row.weight_in_g, row.repetitions, algorithm) {
      Error(_) -> points
      Ok(estimate) -> {
        let estimate = weight.from_grams(float.round(estimate))
        let #(day, _) = timestamp.to_calendar(row.done_at, calendar.utc_offset)
        let date =
          timestamp.from_calendar(
            date: day,
            time: calendar.TimeOfDay(0, 0, 0, 0),
            offset: calendar.utc_offset,
          )
        case points {
          [GraphPoint(previous_date, current), ..previous]
            if previous_date == date
          -> [
            GraphPoint(
              date,
              weight.from_grams({
                int.max(weight.in_grams(current), weight.in_grams(estimate))
              }),
            ),
            ..previous
          ]
          _ -> [GraphPoint(date, estimate), ..points]
        }
      }
    }
  })
  |> list.reverse()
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

pub fn tags_for_session(
  db: pog.Connection,
  session_id: Id(AuthSession),
  exercise_id: Id(Exercise),
) -> Result(List(Id(Tag)), pog.QueryError) {
  sql.select_exercise_tags_by_auth_session(
    db,
    id.to_int(session_id),
    id.to_int(exercise_id),
  )
  |> result.map(fn(returned) {
    list.map(returned.rows, fn(row) { id.from_int(row.tag_id) })
  })
}

pub type UpdateTagsError {
  UpdateTagsExerciseNotFound
  InvalidSelectedTags
  UpdateTagsDbError(pog.QueryError)
}

pub fn update_tags(
  db: pog.Connection,
  session_id: Id(AuthSession),
  exercise_id: Id(Exercise),
  tag_ids: List(Id(Tag)),
) -> Result(Nil, UpdateTagsError) {
  pog.transaction(db, fn(tx) {
    use Nil <- result.try(
      sql.select_exercise_for_tag_update_by_auth_session(
        tx,
        id.to_int(session_id),
        id.to_int(exercise_id),
      )
      |> result.map_error(UpdateTagsDbError)
      |> result.map(db.extract_row)
      |> result.try(option.to_result(_, UpdateTagsExerciseNotFound))
      |> result.replace(Nil),
    )

    use row <- result.try(
      sql.update_exercise_tags_by_auth_session(
        tx,
        id.to_int(session_id),
        id.to_int(exercise_id),
        list.map(tag_ids, id.to_int),
      )
      |> result.map_error(UpdateTagsDbError)
      |> result.map(db.extract_row)
      |> result.try(option.to_result(_, UpdateTagsExerciseNotFound)),
    )

    case row.tags_valid {
      True -> Ok(Nil)
      False -> Error(InvalidSelectedTags)
    }
  })
  |> result.map_error(fn(error) {
    case error {
      pog.TransactionQueryError(error) -> UpdateTagsDbError(error)
      pog.TransactionRolledBack(error) -> error
    }
  })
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
