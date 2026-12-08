import gleam/result
import gym_graphs/id.{type Id}
import gym_graphs/identity/email_verification_code
import gym_graphs/identity/mails
import gym_graphs/identity/session
import gym_graphs/identity/sql
import gym_graphs/mail
import pog

pub type StartError {
  EmailAlreadyUsed
  DatabaseError(pog.QueryError)
  MailError(mail.SendError)
}

pub fn start(db: pog.Connection, mailer: mail.Mailer, email: Email) {
  let code = email_verification_code.generate()
  let secret = session.generate_secret()
  let secret_hash =
    secret |> session.hash_secret |> session.secret_hash_to_bit_array

  use sign_up_session <- result.try(
    sql.create_sign_up_session(
      db,
      secret_hash,
      email.value,
      code |> email_verification_code.to_string,
    )
    |> result.map_error(DatabaseError)
    |> result.try(fn(rows) {
      case rows {
        pog.Returned(_, rows: [entity]) ->
          Ok(map_sign_up_session(entity.id, entity.email_address))
        pog.Returned(_, rows: _) -> Error(EmailAlreadyUsed)
      }
    }),
  )

  use Nil <- result.try(
    mailer(email.value, mails.sign_up_code(code))
    |> result.map_error(MailError),
  )

  Ok(session.encode_token(sign_up_session.id, secret))
}

pub opaque type Email {
  Email(value: String)
}

pub fn to_email(value: String) {
  Email(value)
}

type SignUpSession {
  SignUpSession(id: Id(SignUpSession), email: Email)
}

fn map_sign_up_session(id: Int, email: String) {
  SignUpSession(id: id.from_int(id), email: Email(email))
}
