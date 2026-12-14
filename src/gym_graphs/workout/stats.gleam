import gleam/option.{type Option}
import gleam/result
import gym_graphs/db
import gym_graphs/id.{type Id}
import gym_graphs/identity/session.{type AuthSession}
import gym_graphs/weight.{type Weight}
import gym_graphs/workout/sql
import pog

pub type Summary {
  Summary(
    total_volume: Weight,
    total_sets: Int,
    total_weight: Weight,
    exercises_count: Int,
  )
}

pub fn for_session(
  db: pog.Connection,
  session_id: Id(AuthSession),
) -> Result(Option(Summary), pog.QueryError) {
  sql.select_stats_by_auth_session(db, id.to_int(session_id))
  |> result.map(db.extract_row)
  |> result.map(
    option.map(_, fn(row) {
      Summary(
        total_volume: weight.from_grams(row.total_volume_in_g),
        total_sets: row.total_sets,
        total_weight: weight.from_grams(row.total_weight_in_g),
        exercises_count: row.exercises_count,
      )
    }),
  )
}
