import gleam/option
import gleam/result
import gleam/string
import gym_graphs/ctx.{type Ctx}
import gym_graphs/id.{type Id}
import gym_graphs/identity/account_deletion
import gym_graphs/identity/auth.{type AuthSession}
import gym_graphs/identity/session
import gym_graphs/web/account/view as account_view
import gym_graphs/web/account_deletion/form as account_deletion_form
import gym_graphs/web/account_deletion/guard
import gym_graphs/web/account_deletion/view
import gym_graphs/web/cookies
import gym_graphs/web/web
import wisp.{type Request, type Response}

pub fn view_verify_password_page(
  req: Request,
  auth_session_id: Id(AuthSession),
  ctx: Ctx,
) -> Response {
  use deletion_session <- guard.require_unverified(req, auth_session_id, ctx)

  account_deletion_form.verify_password()
  |> view.verify_password_form(deletion_session.email)
  |> view.verify_password_page()
  |> web.document_response(200)
}

pub fn start(
  req: Request,
  auth_session_id: Id(AuthSession),
  ctx: Ctx,
) -> Response {
  let account_deletion_token =
    account_deletion.start(ctx.db, auth_session_id)
    |> result.map(session.encoded_token_to_string)

  case account_deletion_token {
    Ok(token) ->
      web.redirect(req, "/delete-account/verify-password")
      |> cookies.set(req, cookies.AccountDeletion, token)
    Error(account_deletion.AuthSessionNotFound) ->
      web.redirect(req, "/sign-in")
      |> cookies.clear(req, cookies.Auth)
      |> cookies.clear(req, cookies.AccountDeletion)
    Error(account_deletion.DatabaseError(error)) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      account_view.delete_account_row(option.Some("Please try again."))
      |> web.html_response(500)
    }
  }
}
