import gleam/option
import gleam/result
import gleam/time/timestamp
import gym_graphs/db
import gym_graphs/id.{type Id}
import gym_graphs/identity/email.{type Email}
import gym_graphs/identity/email_verification_code.{type EmailVerificationCode}
import gym_graphs/identity/mails
import gym_graphs/identity/session.{type EncodedToken, type SessionSecretHash}
import gym_graphs/identity/sql
import gym_graphs/mail.{type Mailer}
import gym_graphs/web/cookies
import pog

pub type StartError {
  UserNotFound
  DatabaseError(pog.QueryError)
  MailError(mail.SendError)
}

pub fn start(
  db: pog.Connection,
  mailer: Mailer,
  email: Email,
) -> Result(EncodedToken, StartError) {
  let code = email_verification_code.generate()

  let secret = session.generate_secret()
  let secret_hash =
    secret |> session.hash_secret |> session.secret_hash_to_bit_array

  use reset_session_id <- result.try(
    sql.create_password_reset_session(
      db,
      email.to_string(email),
      secret_hash,
      email_verification_code.hash(code),
    )
    |> result.map(db.extract_row)
    |> result.map_error(DatabaseError)
    |> result.try(option.to_result(_, UserNotFound))
    |> result.map(fn(e) { id.from_int(e.id) }),
  )

  use Nil <- result.try(
    mailer(email.to_string(email), mails.password_reset_code(code))
    |> result.map_error(MailError),
  )

  let token = session.encode_token(reset_session_id, secret)

  Ok(token)
}

pub type PasswordResetSession {
  PasswordResetSession(
    id: Id(PasswordResetSession),
    email: Email,
    secret_hash: SessionSecretHash,
    email_code_hash: String,
    user_identity_verified_at: option.Option(timestamp.Timestamp),
  )
}

pub type VerifyTokenError {
  MalformedToken
  DbError(pog.QueryError)
  PasswordResetSessionNotFound
  InvalidSecret
}

pub fn verify_token(db: pog.Connection, token: String) {
  use #(id, secret) <- result.try(
    session.decode_token(token) |> result.replace_error(MalformedToken),
  )

  use reset_session <- result.try(
    sql.select_password_reset_session(
      db,
      id.to_int(id),
      cookies.max_age(cookies.PasswordReset),
    )
    |> result.map(db.extract_row)
    |> result.map_error(DbError)
    |> result.try(option.to_result(_, PasswordResetSessionNotFound))
    |> result.map(fn(entity) {
      PasswordResetSession(
        id: id.from_int(entity.id),
        email: email.from_string(entity.email_address),
        secret_hash: session.bit_array_to_secret_hash(entity.secret_hash),
        email_code_hash: entity.email_code_hash,
        user_identity_verified_at: entity.user_identity_verified_at,
      )
    }),
  )

  use Nil <- result.try(
    session.verify(reset_session.secret_hash, secret)
    |> result.replace_error(InvalidSecret),
  )

  Ok(reset_session)
}

pub type VerifyEmailCodeError {
  InvalidCode
  VerifyEmailCodeDatabaseFailure(pog.QueryError)
  SessionNoLongerValid
}

pub fn cancel(id: Id(PasswordResetSession), db: pog.Connection) {
  sql.delete_password_reset_session(db, id.to_int(id))
  |> result.replace(Nil)
}

pub fn verify_email_code(
  reset_session: PasswordResetSession,
  code: EmailVerificationCode,
  db: pog.Connection,
) -> Result(Nil, VerifyEmailCodeError) {
  use Nil <- result.try(
    email_verification_code.verify_hash(reset_session.email_code_hash, code)
    |> result.replace_error(InvalidCode),
  )

  sql.verify_password_reset_session(
    db,
    id.to_int(reset_session.id),
    cookies.max_age(cookies.PasswordReset),
  )
  |> result.map(db.extract_row)
  |> result.map_error(VerifyEmailCodeDatabaseFailure)
  |> result.try(option.to_result(_, SessionNoLongerValid))
  |> result.replace(Nil)
}
