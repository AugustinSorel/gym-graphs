import gleam/option
import gleam/result
import gleam/string
import gym_graphs/ctx.{type Ctx}
import gym_graphs/identity/sign_up.{type SignUpSession}
import gym_graphs/web/cookies
import gym_graphs/web/web
import wisp.{type Request, type Response}

pub fn require_unverified(
  req: Request,
  ctx: Ctx,
  next: fn(SignUpSession) -> Response,
) -> Response {
  use sign_up_session <- require(req, ctx)

  let verified = option.is_some(sign_up_session.email_address_verified_at)

  case verified {
    True -> web.redirect(req, "/sign-up/set-password")
    False -> next(sign_up_session)
  }
}

pub fn require_verified(
  req: Request,
  ctx: Ctx,
  next: fn(SignUpSession) -> Response,
) -> Response {
  use sign_up_session <- require(req, ctx)

  let verified = option.is_some(sign_up_session.email_address_verified_at)

  case verified {
    True -> next(sign_up_session)
    False -> wisp.redirect("/sign-up/verify-email-address")
  }
}

pub fn require(
  req: Request,
  ctx: Ctx,
  next: fn(SignUpSession) -> Response,
) -> Response {
  let token =
    wisp.get_cookie(req, cookies.sign_up_session().name, wisp.Signed)
    |> result.map_error(fn(_) { restart_sign_up(req) })

  use token <- web.require_ok(token)

  case sign_up.verify_token(ctx.db, token) {
    Ok(sign_up_session) -> next(sign_up_session)
    Error(sign_up.MalformedToken)
    | Error(sign_up.SignUpSessionNotFound)
    | Error(sign_up.InvalidSecret) -> restart_sign_up(req)
    Error(sign_up.DbError(error)) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      wisp.internal_server_error()
    }
  }
}

fn restart_sign_up(req: Request) -> Response {
  web.redirect(req, to: "/sign-up")
  |> wisp.set_cookie(req, cookies.sign_up_session().name, "", wisp.Signed, 0)
}
