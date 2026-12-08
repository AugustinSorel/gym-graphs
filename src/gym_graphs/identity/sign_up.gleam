import gleam/result
import gym_graphs/id.{type Id}
import gym_graphs/identity/email_verification_code
import gym_graphs/identity/session
import gym_graphs/identity/sql
import pog

pub type StartError {
  EmailAlreadyUsed
  DatabaseError(pog.QueryError)
}

pub fn start(db: pog.Connection) {
  let secret = session.generate_secret()
  let secret_hash =
    secret |> session.hash_secret |> session.secret_hash_to_bit_array

  let code =
    email_verification_code.generate() |> email_verification_code.to_string

  use sign_up_session <- result.try(
    sql.create_sign_up_session(db, secret_hash, "", code)
    |> result.map_error(DatabaseError)
    |> result.try(fn(rows) {
      case rows {
        pog.Returned(_, rows: [entity]) -> Ok(map_sign_up_session(entity.id))
        pog.Returned(_, rows: _) -> Error(EmailAlreadyUsed)
      }
    }),
  )

  //TODO: send email and code

  Ok(session.encode_token(sign_up_session.id, secret))
}

type SignUpSession {
  SignUpSession(id: Id(SignUpSession))
}

fn map_sign_up_session(id: Int) {
  SignUpSession(id: id.from_int(id))
}
