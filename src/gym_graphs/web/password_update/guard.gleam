import gleam/option
import gleam/result
import gleam/string
import gym_graphs/ctx.{type Ctx}
import gym_graphs/id.{type Id}
import gym_graphs/identity/password_update.{type PasswordUpdateSession}
import gym_graphs/identity/session.{type AuthSession}
import gym_graphs/web/cookies
import gym_graphs/web/web
import wisp.{type Request, type Response}

pub fn require_unverified(
  req: Request,
  auth_session_id: Id(AuthSession),
  ctx: Ctx,
  next: fn(PasswordUpdateSession) -> Response,
) -> Response {
  use update_session <- require(req, auth_session_id, ctx)

  case option.is_some(update_session.user_identity_verified_at) {
    True -> web.redirect(req, "/update-password/set-new-password")
    False -> next(update_session)
  }
}

pub fn require_verified(
  req: Request,
  auth_session_id: Id(AuthSession),
  ctx: Ctx,
  next: fn(PasswordUpdateSession) -> Response,
) -> Response {
  use update_session <- require(req, auth_session_id, ctx)

  case option.is_some(update_session.user_identity_verified_at) {
    True -> next(update_session)
    False -> web.redirect(req, "/update-password/verify-password")
  }
}

pub fn require(
  req: Request,
  auth_session_id: Id(AuthSession),
  ctx: Ctx,
  next: fn(PasswordUpdateSession) -> Response,
) -> Response {
  let token =
    cookies.get(req, cookies.PasswordUpdate)
    |> result.map_error(fn(_) {
      web.redirect(req, "/account")
      |> cookies.clear(req, cookies.PasswordUpdate)
    })

  use token <- web.require_ok(token)

  case password_update.verify_token(ctx.db, token, auth_session_id) {
    Ok(update_session) -> next(update_session)
    Error(password_update.MalformedToken)
    | Error(password_update.PasswordUpdateSessionNotFound)
    | Error(password_update.InvalidSecret) ->
      web.redirect(req, "/account")
      |> cookies.clear(req, cookies.PasswordUpdate)
    Error(password_update.DbError(error)) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      wisp.internal_server_error()
    }
  }
}
