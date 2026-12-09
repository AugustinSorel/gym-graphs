import gleam/float
import gleam/time/duration
import wisp.{type Request, type Response}

pub type Session {
  SignUp
  Auth
  PasswordReset
  PasswordUpdate
  AccountDeletion
}

pub fn name(session: Session) {
  case session {
    SignUp -> "sign_up_session_token"
    Auth -> "auth_session_token"
    PasswordReset -> "password_reset_session_token"
    PasswordUpdate -> "password_update_session_token"
    AccountDeletion -> "account_deletion_session_token"
  }
}

pub fn max_age(session: Session) {
  case session {
    SignUp -> duration.hours(24) |> duration.to_seconds |> float.round
    Auth -> duration.hours(24 * 7) |> duration.to_seconds |> float.round
    PasswordReset -> duration.hours(1) |> duration.to_seconds |> float.round
    PasswordUpdate -> duration.hours(1) |> duration.to_seconds |> float.round
    AccountDeletion -> duration.hours(1) |> duration.to_seconds |> float.round
  }
}

pub fn clear(res: Response, req: Request, session: Session) {
  wisp.set_cookie(
    res,
    req,
    name: name(session),
    value: "",
    security: wisp.Signed,
    max_age: 0,
  )
}

pub fn set(res: Response, req: Request, session: Session, value: String) {
  wisp.set_cookie(
    res,
    req,
    name: name(session),
    value:,
    security: wisp.Signed,
    max_age: max_age(session),
  )
}

pub fn get(req: Request, session: Session) {
  wisp.get_cookie(req, name(session), wisp.Signed)
}
