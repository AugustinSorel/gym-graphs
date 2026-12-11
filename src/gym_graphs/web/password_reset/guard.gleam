import gleam/option
import gleam/result
import gleam/string
import gym_graphs/ctx.{type Ctx}
import gym_graphs/identity/password_reset.{type PasswordResetSession}
import gym_graphs/web/cookies
import gym_graphs/web/web
import wisp.{type Request, type Response}

pub fn require_unverified(
  req: Request,
  ctx: Ctx,
  next: fn(PasswordResetSession) -> Response,
) -> Response {
  use reset_session <- require(req, ctx)

  case option.is_some(reset_session.user_identity_verified_at) {
    True -> web.redirect(req, "/reset-password/set-new-password")
    False -> next(reset_session)
  }
}

pub fn require(
  req: Request,
  ctx: Ctx,
  next: fn(PasswordResetSession) -> Response,
) -> Response {
  let token =
    cookies.get(req, cookies.PasswordReset)
    |> result.map_error(fn(_) {
      web.redirect(req, "/reset-password")
      |> cookies.clear(req, cookies.PasswordReset)
    })

  use token <- web.require_ok(token)

  case password_reset.verify_token(ctx.db, token) {
    Ok(reset_session) -> next(reset_session)
    Error(password_reset.MalformedToken)
    | Error(password_reset.PasswordResetSessionNotFound)
    | Error(password_reset.InvalidSecret) ->
      web.redirect(req, "/reset-password")
      |> cookies.clear(req, cookies.PasswordReset)
    Error(password_reset.DbError(error)) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      wisp.internal_server_error()
    }
  }
}

pub fn require_verified(
  req: Request,
  ctx: Ctx,
  next: fn(PasswordResetSession) -> Response,
) -> Response {
  use reset_session <- require(req, ctx)

  case option.is_some(reset_session.user_identity_verified_at) {
    True -> next(reset_session)
    False -> web.redirect(req, "/reset-password/verify-email-code")
  }
}
