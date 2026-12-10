import gleam/option
import gleam/result
import gleam/time/timestamp
import gym_graphs/account_seed
import gym_graphs/db
import gym_graphs/id.{type Id}
import gym_graphs/identity/account
import gym_graphs/identity/email.{type Email}
import gym_graphs/identity/email_verification_code.{type EmailVerificationCode}
import gym_graphs/identity/mails
import gym_graphs/identity/session.{type EncodedToken, type SessionSecretHash}
import gym_graphs/identity/sql
import gym_graphs/mail.{type Mailer}
import gym_graphs/web/cookies
import pog

pub type StartError {
  EmailAlreadyUsed
  DatabaseError(pog.QueryError)
  MailError(mail.SendError)
}

//FIX: make start not leak email
pub fn start(db: pog.Connection, mailer: Mailer, email: Email) {
  let code = email_verification_code.generate()
  let secret = session.generate_secret()
  let secret_hash =
    secret |> session.hash_secret |> session.secret_hash_to_bit_array

  use sign_up_session <- result.try(
    sql.create_sign_up_session(
      db,
      secret_hash,
      email |> email.to_string(),
      code |> email_verification_code.to_string,
    )
    |> result.map(db.extract_row)
    |> result.map_error(DatabaseError)
    |> result.try(option.to_result(_, EmailAlreadyUsed))
    |> result.map(fn(entity) {
      map_sign_up_session(
        entity.id,
        entity.email_address,
        entity.secret_hash,
        entity.email_address_verified_at,
        entity.email_address_verification_code,
      )
    }),
  )

  use Nil <- result.try(
    mailer(email.to_string(email), mails.sign_up_code(code))
    |> result.map_error(MailError),
  )

  Ok(session.encode_token(sign_up_session.id, secret))
}

pub type EmailVerificationError {
  InvalidCode
  VerifyEmailDatabaseFailure(pog.QueryError)
  SessionNoLongerValid
}

pub fn verify_email(
  sign_up_session: SignUpSession,
  code: EmailVerificationCode,
  db: pog.Connection,
) -> Result(Nil, EmailVerificationError) {
  use Nil <- result.try(
    email_verification_code.verify(sign_up_session.code, code)
    |> result.replace_error(InvalidCode),
  )

  sql.verify_sign_up_session(
    db,
    id.to_int(sign_up_session.id),
    session.secret_hash_to_bit_array(sign_up_session.secret_hash),
    email_verification_code.to_string(sign_up_session.code),
    cookies.max_age(cookies.SignUp),
  )
  |> result.map(db.extract_row)
  |> result.map_error(VerifyEmailDatabaseFailure)
  |> result.try(option.to_result(_, SessionNoLongerValid))
  |> result.replace(Nil)
}

pub fn resend(sign_up_session: SignUpSession, mailer: Mailer) {
  mailer(
    email.to_string(sign_up_session.email),
    mails.sign_up_code(sign_up_session.code),
  )
}

pub fn cancel(id: Id(SignUpSession), db: pog.Connection) {
  sql.delete_sign_up_session(db, id.to_int(id))
  |> result.replace(Nil)
}

pub type SetPasswordError {
  SetPasswordDatabaseFailure(pog.QueryError)
  SignUpSessionNoLongerValid
}

pub fn set_password(
  sign_up_session: SignUpSession,
  password: String,
  db: pog.Connection,
) -> Result(EncodedToken, SetPasswordError) {
  let name =
    sign_up_session.email |> account.generate_name |> account.name_to_string

  let password_hash =
    password |> account.hash_password() |> account.password_hash_to_string

  pog.transaction(db, fn(tx) {
    use user_id <- result.try(
      sql.create_user(
        tx,
        password_hash,
        name,
        id.to_int(sign_up_session.id),
        session.secret_hash_to_bit_array(sign_up_session.secret_hash),
        cookies.max_age(cookies.SignUp),
      )
      |> result.map(db.extract_row)
      |> result.map_error(SetPasswordDatabaseFailure)
      |> result.try(option.to_result(_, SignUpSessionNoLongerValid))
      |> result.map(fn(entity) { id.from_int(entity.id) }),
    )

    use Nil <- result.try(
      account_seed.create(tx, user_id)
      |> result.map_error(SetPasswordDatabaseFailure),
    )

    let secret = session.generate_secret()
    let secret_hash =
      secret |> session.hash_secret |> session.secret_hash_to_bit_array

    use auth_session_id <- result.try(
      sql.create_auth_session(tx, id.to_int(user_id), secret_hash)
      |> result.map(db.assert_row)
      |> result.map_error(SetPasswordDatabaseFailure)
      |> result.map(fn(entity) { id.from_int(entity.id) }),
    )

    let token = session.encode_token(auth_session_id, secret)

    Ok(token)
  })
  |> result.map_error(fn(error) {
    case error {
      pog.TransactionRolledBack(error) -> error
      pog.TransactionQueryError(error) -> SetPasswordDatabaseFailure(error)
    }
  })
}

pub type VerifyTokenError {
  MalformedToken
  DbError(pog.QueryError)
  SignUpSessionNotFound
  InvalidSecret
}

pub fn verify_token(db: pog.Connection, token: String) {
  use #(id, secret) <- result.try(
    session.decode_token(token) |> result.replace_error(MalformedToken),
  )

  use sign_up_session <- result.try(
    sql.select_sign_up_session(
      db,
      id.to_int(id),
      cookies.max_age(cookies.SignUp),
    )
    |> result.map(db.extract_row)
    |> result.map_error(DbError)
    |> result.try(option.to_result(_, SignUpSessionNotFound))
    |> result.map(fn(entity) {
      map_sign_up_session(
        entity.id,
        entity.email_address,
        entity.secret_hash,
        entity.email_address_verified_at,
        entity.email_address_verification_code,
      )
    }),
  )

  use Nil <- result.try(
    session.verify(sign_up_session.secret_hash, secret)
    |> result.replace_error(InvalidSecret),
  )

  Ok(sign_up_session)
}

pub type SignUpSession {
  SignUpSession(
    id: Id(SignUpSession),
    email: Email,
    secret_hash: SessionSecretHash,
    email_address_verified_at: option.Option(timestamp.Timestamp),
    code: EmailVerificationCode,
  )
}

fn map_sign_up_session(
  id: Int,
  email: String,
  secret_hash: BitArray,
  email_address_verified_at: option.Option(timestamp.Timestamp),
  code: String,
) {
  SignUpSession(
    id: id.from_int(id),
    email: email.from_string(email),
    secret_hash: session.bit_array_to_secret_hash(secret_hash),
    email_address_verified_at:,
    code: email_verification_code.from_string(code),
  )
}
