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

pub type PasswordUpdateSession {
  PasswordUpdateSession(
    id: Id(PasswordUpdateSession),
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

  use update_session_id <- result.try(
    sql.create_password_update_session(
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

  Ok(session.encode_token(update_session_id, secret))
}

pub type VerifyTokenError {
  MalformedToken
  PasswordUpdateSessionNotFound
  InvalidSecret
  DbError(pog.QueryError)
}

pub fn verify_token(
  db: pog.Connection,
  token: String,
  auth_session_id: Id(AuthSession),
) -> Result(PasswordUpdateSession, VerifyTokenError) {
  use #(update_id, secret) <- result.try(
    session.decode_token(token) |> result.replace_error(MalformedToken),
  )

  use update_session <- result.try(
    sql.select_password_update_session(
      db,
      id.to_int(update_id),
      id.to_int(auth_session_id),
      cookies.max_age(cookies.PasswordUpdate),
    )
    |> result.map(db.extract_row)
    |> result.map_error(DbError)
    |> result.try(option.to_result(_, PasswordUpdateSessionNotFound))
    |> result.map(fn(row) {
      PasswordUpdateSession(
        id: id.from_int(row.id),
        auth_session_id: id.from_int(row.auth_session_id),
        secret_hash: session.bit_array_to_secret_hash(row.secret_hash),
        email: email.from_string(row.email_address),
        user_identity_verified_at: row.user_identity_verified_at,
      )
    }),
  )

  use Nil <- result.try(
    session.verify(update_session.secret_hash, secret)
    |> result.replace_error(InvalidSecret),
  )

  Ok(update_session)
}

pub type VerifyPasswordError {
  IncorrectPassword
  SessionNoLongerValid
  VerifyPasswordDatabaseFailure(pog.QueryError)
}

pub fn verify_password(
  db: pog.Connection,
  update_session: PasswordUpdateSession,
  password: String,
) -> Result(Nil, VerifyPasswordError) {
  use user <- result.try(
    sql.select_user_by_auth_session(
      db,
      id.to_int(update_session.auth_session_id),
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

  sql.verify_password_update_session(
    db,
    id.to_int(update_session.id),
    id.to_int(update_session.auth_session_id),
    session.secret_hash_to_bit_array(update_session.secret_hash),
    account.password_hash_to_string(user.password_hash),
    cookies.max_age(cookies.PasswordUpdate),
    cookies.max_age(cookies.Auth),
  )
  |> result.map_error(VerifyPasswordDatabaseFailure)
  |> result.map(db.extract_row)
  |> result.try(option.to_result(_, SessionNoLongerValid))
  |> result.replace(Nil)
}

pub type SetPasswordError {
  UpdateSessionNoLongerValid
  SetPasswordDatabaseFailure(pog.QueryError)
}

pub fn set_password(
  db: pog.Connection,
  update_session: PasswordUpdateSession,
  password: String,
) -> Result(Nil, SetPasswordError) {
  let password_hash =
    password |> account.hash_password |> account.password_hash_to_string

  pog.transaction(db, fn(tx) {
    use user <- result.try(
      sql.complete_password_update_session(
        tx,
        id.to_int(update_session.id),
        id.to_int(update_session.auth_session_id),
        session.secret_hash_to_bit_array(update_session.secret_hash),
        password_hash,
        cookies.max_age(cookies.PasswordUpdate),
        cookies.max_age(cookies.Auth),
      )
      |> result.map_error(SetPasswordDatabaseFailure)
      |> result.map(db.extract_row)
      |> result.try(option.to_result(_, UpdateSessionNoLongerValid)),
    )

    use _ <- result.try(
      sql.delete_password_update_sessions_for_user(tx, user.id)
      |> result.map_error(SetPasswordDatabaseFailure),
    )

    sql.delete_password_reset_sessions_for_user(tx, user.id)
    |> result.map_error(SetPasswordDatabaseFailure)
    |> result.replace(Nil)
  })
  |> result.map_error(fn(error) {
    case error {
      pog.TransactionRolledBack(error) -> error
      pog.TransactionQueryError(error) -> SetPasswordDatabaseFailure(error)
    }
  })
}

pub fn cancel(
  db: pog.Connection,
  update_session: PasswordUpdateSession,
) -> Result(Nil, pog.QueryError) {
  sql.delete_password_update_session(
    db,
    id.to_int(update_session.id),
    id.to_int(update_session.auth_session_id),
    session.secret_hash_to_bit_array(update_session.secret_hash),
  )
  |> result.replace(Nil)
}
