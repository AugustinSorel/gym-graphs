import gleam/bool
import gleam/option
import gleam/result
import gleam/time/timestamp.{type Timestamp}
import gym_graphs/db
import gym_graphs/id.{type Id}
import gym_graphs/identity/account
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

pub type VerifyPasswordError {
  IncorrectPassword
  SessionNoLongerValid
  VerifyPasswordDatabaseFailure(pog.QueryError)
}

pub fn verify_password(
  db: pog.Connection,
  deletion_session: AccountDeletionSession,
  password: String,
) -> Result(Nil, VerifyPasswordError) {
  use user <- result.try(
    sql.select_user_by_auth_session(
      db,
      id.to_int(deletion_session.auth_session_id),
    )
    |> result.map_error(VerifyPasswordDatabaseFailure)
    |> result.map(db.extract_row)
    |> result.try(option.to_result(_, SessionNoLongerValid))
    |> result.map(fn(row) {
      account.map_user(row.id, row.name, row.password_hash)
    }),
  )

  use <- bool.guard(
    when: !account.verify_password(user.password_hash, password),
    return: Error(IncorrectPassword),
  )

  sql.verify_account_deletion_session(
    db,
    id.to_int(deletion_session.id),
    id.to_int(deletion_session.auth_session_id),
    session.secret_hash_to_bit_array(deletion_session.secret_hash),
    account.password_hash_to_string(user.password_hash),
    cookies.max_age(cookies.AccountDeletion),
    cookies.max_age(cookies.Auth),
  )
  |> result.map_error(VerifyPasswordDatabaseFailure)
  |> result.map(db.extract_row)
  |> result.try(option.to_result(_, SessionNoLongerValid))
  |> result.replace(Nil)
}

pub type ConfirmError {
  DeletionSessionNoLongerValid
  ConfirmDatabaseFailure(pog.QueryError)
}

pub fn confirm(
  db: pog.Connection,
  deletion_session: AccountDeletionSession,
) -> Result(Nil, ConfirmError) {
  sql.complete_account_deletion_session(
    db,
    id.to_int(deletion_session.id),
    id.to_int(deletion_session.auth_session_id),
    session.secret_hash_to_bit_array(deletion_session.secret_hash),
    cookies.max_age(cookies.AccountDeletion),
    cookies.max_age(cookies.Auth),
  )
  |> result.map_error(ConfirmDatabaseFailure)
  |> result.map(db.extract_row)
  |> result.try(option.to_result(_, DeletionSessionNoLongerValid))
  |> result.replace(Nil)
}

pub fn cancel(
  db: pog.Connection,
  deletion_session: AccountDeletionSession,
) -> Result(Nil, pog.QueryError) {
  sql.delete_account_deletion_session(
    db,
    id.to_int(deletion_session.id),
    id.to_int(deletion_session.auth_session_id),
    session.secret_hash_to_bit_array(deletion_session.secret_hash),
  )
  |> result.replace(Nil)
}
