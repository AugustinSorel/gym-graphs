import gleam/option
import gleam/result
import gym_graphs/db
import gym_graphs/id.{type Id}
import gym_graphs/identity/auth.{type AuthSession}
import gym_graphs/identity/session.{type EncodedToken}
import gym_graphs/identity/sql
import gym_graphs/web/cookies
import pog

pub type StartError {
  AuthSessionNotFound
  DatabaseError(pog.QueryError)
}

pub fn start(
  db: pog.Connection,
  auth_session_id: Id(AuthSession),
) -> Result(EncodedToken, StartError) {
  let secret = session.generate_secret()
  let secret_hash =
    secret |> session.hash_secret |> session.secret_hash_to_bit_array

  use deletion_session_id <- result.try(
    sql.create_account_deletion_session(
      db,
      id.to_int(auth_session_id),
      secret_hash,
      cookies.max_age(cookies.Auth),
    )
    |> result.map_error(DatabaseError)
    |> result.map(db.extract_row)
    |> result.try(option.to_result(_, AuthSessionNotFound))
    |> result.map(fn(row) { id.from_int(row.id) }),
  )

  Ok(session.encode_token(deletion_session_id, secret))
}
