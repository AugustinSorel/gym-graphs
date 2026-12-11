import formal/form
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

pub fn view_confirm_page(
  req: Request,
  auth_session_id: Id(AuthSession),
  ctx: Ctx,
) -> Response {
  use _ <- guard.require_verified(req, auth_session_id, ctx)

  account_deletion_form.confirm()
  |> view.confirm_form()
  |> view.confirm_page()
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

pub fn verify_password(
  req: Request,
  auth_session_id: Id(AuthSession),
  ctx: Ctx,
) -> Response {
  use deletion_session <- guard.require_unverified(req, auth_session_id, ctx)
  use formdata <- wisp.require_form(req)

  let raw_form =
    account_deletion_form.verify_password() |> form.add_values(formdata.values)

  use input <- web.require_ok(
    form.run(raw_form)
    |> result.map_error(fn(form) {
      form
      |> view.verify_password_form(deletion_session.email)
      |> web.html_response(422)
    }),
  )

  case
    account_deletion.verify_password(ctx.db, deletion_session, input.password)
  {
    Ok(Nil) -> web.redirect(req, "/delete-account/confirm")
    Error(account_deletion.IncorrectPassword) ->
      raw_form
      |> form.add_error("root", form.CustomError("Incorrect password."))
      |> view.verify_password_form(deletion_session.email)
      |> web.html_response(422)
    Error(account_deletion.SessionNoLongerValid) ->
      web.redirect(req, "/account")
      |> cookies.clear(req, cookies.AccountDeletion)
    Error(account_deletion.VerifyPasswordDatabaseFailure(error)) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      raw_form
      |> form.add_error("root", form.CustomError("Please try again."))
      |> view.verify_password_form(deletion_session.email)
      |> web.html_response(500)
    }
  }
}

pub fn confirm(
  req: Request,
  auth_session_id: Id(AuthSession),
  ctx: Ctx,
) -> Response {
  use deletion_session <- guard.require_verified(req, auth_session_id, ctx)
  use _ <- wisp.require_form(req)

  case account_deletion.confirm(ctx.db, deletion_session) {
    Ok(Nil) ->
      web.redirect(req, "/sign-in")
      |> cookies.clear(req, cookies.Auth)
      |> cookies.clear(req, cookies.AccountDeletion)
      |> cookies.clear(req, cookies.PasswordReset)
      |> cookies.clear(req, cookies.PasswordUpdate)
    Error(account_deletion.DeletionSessionNoLongerValid) ->
      web.redirect(req, "/account")
      |> cookies.clear(req, cookies.AccountDeletion)
    Error(account_deletion.ConfirmDatabaseFailure(error)) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      account_deletion_form.confirm()
      |> form.add_error("root", form.CustomError("Please try again."))
      |> view.confirm_form()
      |> web.html_response(500)
    }
  }
}

pub fn cancel(
  req: Request,
  auth_session_id: Id(AuthSession),
  ctx: Ctx,
) -> Response {
  use deletion_session <- guard.require(req, auth_session_id, ctx)

  case account_deletion.cancel(ctx.db, deletion_session) {
    Ok(Nil) ->
      web.redirect(req, "/account")
      |> cookies.clear(req, cookies.AccountDeletion)
    Error(error) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      let message =
        form.CustomError("Could not cancel account deletion. Please try again.")
      let body = case
        option.is_some(deletion_session.user_identity_verified_at)
      {
        True ->
          account_deletion_form.confirm()
          |> form.add_error("root", message)
          |> view.confirm_form()
        False ->
          account_deletion_form.verify_password()
          |> form.add_error("root", message)
          |> view.verify_password_form(deletion_session.email)
      }
      body |> web.html_response(500)
    }
  }
}
