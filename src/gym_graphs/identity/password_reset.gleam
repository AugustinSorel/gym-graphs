import gleam/option
import gleam/result
import gym_graphs/db
import gym_graphs/id
import gym_graphs/identity/email.{type Email}
import gym_graphs/identity/email_verification_code
import gym_graphs/identity/mails
import gym_graphs/identity/session.{type EncodedToken}
import gym_graphs/identity/sql
import gym_graphs/mail.{type Mailer}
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
