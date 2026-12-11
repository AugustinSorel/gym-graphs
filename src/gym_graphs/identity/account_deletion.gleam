import gleam/option
import gleam/result
import gleam/time/timestamp.{type Timestamp}
import gym_graphs/db
import gym_graphs/id.{type Id}
import gym_graphs/identity/auth.{type AuthSession}
import gym_graphs/identity/email.{type Email}
import gym_graphs/identity/session.{type EncodedToken, type SessionSecretHash}
import gym_graphs/identity/sql
import gym_graphs/web/cookies
import pog

pub type StartError {
  AuthSessionNotFound
  DatabaseError(pog.QueryError)
}

pub type AccountDeletionSession {
  AccountDeletionSession(
    id: Id(AccountDeletionSession),
    auth_session_id: Id(AuthSession),
    secret_hash: SessionSecretHash,
    email: Email,
    user_identity_verified_at: option.Option(Timestamp),
  )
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

pub type VerifyTokenError {
  MalformedToken
  AccountDeletionSessionNotFound
  InvalidSecret
  DbError(pog.QueryError)
}

pub fn verify_token(
  db: pog.Connection,
  token: String,
  auth_session_id: Id(AuthSession),
) -> Result(AccountDeletionSession, VerifyTokenError) {
  use #(deletion_id, secret) <- result.try(
    session.decode_token(token) |> result.replace_error(MalformedToken),
  )

  use deletion_session <- result.try(
    sql.select_account_deletion_session(
      db,
      id.to_int(deletion_id),
      id.to_int(auth_session_id),
      cookies.max_age(cookies.AccountDeletion),
    )
    |> result.map(db.extract_row)
    |> result.map_error(DbError)
    |> result.try(option.to_result(_, AccountDeletionSessionNotFound))
    |> result.map(fn(row) {
      AccountDeletionSession(
        id: id.from_int(row.id),
        auth_session_id: id.from_int(row.auth_session_id),
        secret_hash: session.bit_array_to_secret_hash(row.secret_hash),
        email: email.from_string(row.email_address),
        user_identity_verified_at: row.user_identity_verified_at,
      )
    }),
  )

  use Nil <- result.try(
    session.verify(deletion_session.secret_hash, secret)
    |> result.replace_error(InvalidSecret),
  )

  Ok(deletion_session)
}
