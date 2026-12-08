import gleam/option
import gleam/result
import gym_graphs/db
import gym_graphs/id.{type Id}
import gym_graphs/identity/session.{type SessionSecretHash}
import gym_graphs/identity/sql
import pog

pub const idle_timeout_seconds: Int = 604_800

pub type VerifyTokenError {
  MalformedToken
  AuthSessionNotFound
  InvalidSecret
  DbError(pog.QueryError)
}

pub fn verify_token(db: pog.Connection, token: String) {
  use #(id, secret) <- result.try(
    session.decode_token(token) |> result.replace_error(MalformedToken),
  )

  use auth_session <- result.try(
    sql.select_auth_session(db, id.to_int(id))
    |> result.map(db.extract_row)
    |> result.map_error(DbError)
    |> result.try(option.to_result(_, AuthSessionNotFound))
    |> result.map(fn(entity) { map_auth_session(entity.id, entity.secret_hash) }),
  )

  use Nil <- result.try(
    session.verify(auth_session.secret_hash, secret)
    |> result.replace_error(InvalidSecret),
  )

  sql.refresh_auth_session(
    db,
    id.to_int(auth_session.id),
    session.secret_hash_to_bit_array(auth_session.secret_hash),
    idle_timeout_seconds,
  )
  |> result.map(db.extract_row)
  |> result.map_error(DbError)
  |> result.try(option.to_result(_, AuthSessionNotFound))
  |> result.replace(Nil)
}

type AuthSession {
  AuthSession(id: Id(AuthSession), secret_hash: SessionSecretHash)
}

fn map_auth_session(id: Int, secret_hash: BitArray) {
  AuthSession(
    id: id.from_int(id),
    secret_hash: session.bit_array_to_secret_hash(secret_hash),
  )
}
