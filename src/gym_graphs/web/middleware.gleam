import gleam/result
import gleam/string
import gym_graphs/ctx
import gym_graphs/identity/auth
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
  use <- wisp.serve_static(req, under: "/static", from: static_dir)

  handle_request(req)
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
  let token =
    wisp.get_cookie(req, cookies.auth_session().name, wisp.Signed)
    |> result.map_error(fn(_) { n() })

  use token <- web.require_ok(token)

  case auth.verify_token(ctx.db, token) {
    Ok(Nil) ->
      web.redirect(req, to: "/exercises")
      |> wisp.set_cookie(
        req,
        name: cookies.auth_session().name,
        value: token,
        security: wisp.Signed,
        max_age: cookies.auth_session().max_age,
      )
    Error(auth.AuthSessionNotFound)
    | Error(auth.MalformedToken)
    | Error(auth.InvalidSecret) -> n()
    Error(auth.DbError(error)) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      wisp.internal_server_error()
    }
  }
}
