import gleam/http
import gleam/result
import gleam/string
import gym_graphs/ctx
import gym_graphs/identity/auth
import gym_graphs/identity/session.{type AuthSession}
import gym_graphs/web/cookies
import gym_graphs/web/web
import wisp.{type Request, type Response}

pub fn global(
  req: Request,
  handle_request: fn(Request) -> Response,
) -> Response {
  let req = wisp.method_override(req)
  use <- wisp.log_request(req)
  use <- wisp.rescue_crashes
  use req <- wisp.handle_head(req)
  use req <- wisp.csrf_known_header_protection(req)

  let static_dir = get_static_directory()

  let response =
    wisp.serve_static(req, under: "/static", from: static_dir, next: fn() {
      handle_request(req)
    })

  case req.method, req.path, response.status {
    http.Get, "/static/" <> _, status
      if status == 200 || status == 206 || status == 304
    ->
      response
      |> wisp.set_header("cache-control", "public, max-age=3600")
    _, _, _ -> response
  }
}

fn get_static_directory() -> String {
  let assert Ok(priv_directory) = wisp.priv_directory("gym_graphs")

  priv_directory <> "/static"
}

pub fn require_guest(
  req: Request,
  ctx: ctx.Ctx,
  n: fn() -> Response,
) -> Response {
  let token = cookies.get(req, cookies.Auth) |> result.map_error(fn(_) { n() })

  use token <- web.require_ok(token)

  case auth.verify_token(ctx.db, token) |> result.replace(Nil) {
    Ok(Nil) ->
      web.redirect(req, to: "/exercises")
      |> cookies.set(req, cookies.Auth, token)
    Error(auth.AuthSessionNotFound)
    | Error(auth.MalformedToken)
    | Error(auth.InvalidSecret) -> n()
    Error(auth.DbError(error)) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      wisp.internal_server_error()
    }
  }
}

pub fn require_auth(
  req: Request,
  ctx: ctx.Ctx,
  n: fn(AuthSession) -> Response,
) -> Response {
  let token =
    cookies.get(req, cookies.Auth)
    |> result.map_error(fn(_) {
      web.redirect(req, "/sign-up") |> cookies.clear(req, cookies.Auth)
    })

  use token <- web.require_ok(token)

  case auth.verify_token(ctx.db, token) {
    Ok(auth_session) ->
      n(auth_session) |> cookies.renew(req, cookies.Auth, token)
    Error(auth.AuthSessionNotFound)
    | Error(auth.MalformedToken)
    | Error(auth.InvalidSecret) ->
      web.redirect(req, "/sign-up") |> cookies.clear(req, cookies.Auth)
    Error(auth.DbError(error)) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      wisp.internal_server_error()
    }
  }
}
