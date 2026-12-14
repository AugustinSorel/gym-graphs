import gleam/result
import gym_graphs/db
import gym_graphs/id.{type Id}
import gym_graphs/identity/session.{type AuthSession}
import gym_graphs/workout/sql
import pog

pub fn count_for_session(
  db: pog.Connection,
  session_id: Id(AuthSession),
) -> Result(Int, pog.QueryError) {
  sql.count_exercises_by_auth_session(db, id.to_int(session_id))
  |> result.map(db.assert_row)
  |> result.map(fn(row) { row.total_count })
}
