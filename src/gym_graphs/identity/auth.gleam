import gleam/bool
import gleam/option
import gleam/result
import gym_graphs/db
import gym_graphs/id.{type Id}
import gym_graphs/identity/account
import gym_graphs/identity/email.{type Email}
import gym_graphs/identity/session.{type SessionSecretHash}
import gym_graphs/identity/sql
import gym_graphs/web/cookies
import pog

pub type SignInError {
  InvalidCredentials
  SignInDbError(pog.QueryError)
}

pub fn sign_in(email: Email, password: String, db: pog.Connection) {
  use user <- result.try(
    sql.select_user_by_email(db, email.to_string(email))
    |> result.map_error(SignInDbError)
    |> result.map(db.extract_row)
    |> result.try(option.to_result(_, InvalidCredentials))
    |> result.map(fn(entity) {
      account.map_user(entity.id, entity.name, entity.password_hash)
    }),
  )

  let password_valid = account.verify_password(user.password_hash, password)

  use <- bool.guard(when: !password_valid, return: Error(InvalidCredentials))

  let secret = session.generate_secret()
  let secret_hash =
    secret |> session.hash_secret |> session.secret_hash_to_bit_array

  use auth_session_id <- result.try(
    sql.create_auth_session_if_password_matches(
      db,
      id.to_int(user.id),
      account.password_hash_to_string(user.password_hash),
      secret_hash,
    )
    |> result.map_error(SignInDbError)
    |> result.map(db.extract_row)
    |> result.try(option.to_result(_, InvalidCredentials))
    |> result.map(fn(entity) { id.from_int(entity.id) }),
  )

  let token = session.encode_token(auth_session_id, secret)

  Ok(token)
}

pub fn sign_out(auth_session_id: Id(AuthSession), db: pog.Connection) {
  sql.delete_auth_session(db, id.to_int(auth_session_id))
  |> result.replace(Nil)
}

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

  use Nil <- result.try(
    sql.refresh_auth_session(
      db,
      id.to_int(auth_session.id),
      session.secret_hash_to_bit_array(auth_session.secret_hash),
      cookies.max_age(cookies.Auth),
    )
    |> result.map(db.extract_row)
    |> result.map_error(DbError)
    |> result.try(option.to_result(_, AuthSessionNotFound))
    |> result.replace(Nil),
  )

  Ok(auth_session)
}

pub type AuthSession {
  AuthSession(id: Id(AuthSession), secret_hash: SessionSecretHash)
}

fn map_auth_session(id: Int, secret_hash: BitArray) {
  AuthSession(
    id: id.from_int(id),
    secret_hash: session.bit_array_to_secret_hash(secret_hash),
  )
}
