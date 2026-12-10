import gleam/option
import gleam/result
import gleam/string
import gym_graphs/ctx.{type Ctx}
import gym_graphs/id.{type Id}
import gym_graphs/identity/auth.{type AuthSession}
import gym_graphs/identity/password_update
import gym_graphs/identity/session
import gym_graphs/web/account/view as account_view
import gym_graphs/web/cookies
import gym_graphs/web/password_update/form as password_update_form
import gym_graphs/web/password_update/guard
import gym_graphs/web/password_update/view
import gym_graphs/web/web
import wisp.{type Request, type Response}

pub fn view_verify_password_page(
  req: Request,
  auth_session_id: Id(AuthSession),
  ctx: Ctx,
) -> Response {
  use update_session <- guard.require_unverified(req, auth_session_id, ctx)

  password_update_form.verify_password()
  |> view.verify_password_form(update_session.email)
  |> view.verify_password_page()
  |> web.document_response(200)
}

pub fn start(
  req: Request,
  auth_session_id: Id(AuthSession),
  ctx: Ctx,
) -> Response {
  let password_update_token =
    password_update.start(ctx.db, auth_session_id)
    |> result.map(session.encoded_token_to_string)

  case password_update_token {
    Ok(token) ->
      web.redirect(req, "/update-password/verify-password")
      |> cookies.set(req, cookies.PasswordUpdate, token)
    Error(password_update.AuthSessionNotFound) ->
      web.redirect(req, "/sign-in")
      |> cookies.clear(req, cookies.Auth)
      |> cookies.clear(req, cookies.PasswordUpdate)
    Error(password_update.DatabaseError(error)) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      account_view.update_password_row(option.Some("Please try again."))
      |> web.html_response(500)
    }
  }
}
