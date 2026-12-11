import formal/form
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

pub fn view_set_password_page(
  req: Request,
  auth_session_id: Id(AuthSession),
  ctx: Ctx,
) -> Response {
  use update_session <- guard.require_verified(req, auth_session_id, ctx)

  password_update_form.set_password()
  |> view.set_password_form(update_session.email)
  |> view.set_password_page()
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

pub fn verify_password(
  req: Request,
  auth_session_id: Id(AuthSession),
  ctx: Ctx,
) -> Response {
  use update_session <- guard.require_unverified(req, auth_session_id, ctx)
  use formdata <- wisp.require_form(req)

  let raw_form =
    password_update_form.verify_password() |> form.add_values(formdata.values)

  use input <- web.require_ok(
    form.run(raw_form)
    |> result.map_error(fn(form) {
      form
      |> view.verify_password_form(update_session.email)
      |> web.html_response(422)
    }),
  )

  case password_update.verify_password(ctx.db, update_session, input.password) {
    Ok(Nil) -> web.redirect(req, "/update-password/set-new-password")
    Error(password_update.IncorrectPassword) ->
      raw_form
      |> form.add_error("root", form.CustomError("Incorrect password."))
      |> view.verify_password_form(update_session.email)
      |> web.html_response(422)
    Error(password_update.SessionNoLongerValid) ->
      web.redirect(req, "/account")
      |> cookies.clear(req, cookies.PasswordUpdate)
    Error(password_update.VerifyPasswordDatabaseFailure(error)) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      raw_form
      |> form.add_error("root", form.CustomError("Please try again."))
      |> view.verify_password_form(update_session.email)
      |> web.html_response(500)
    }
  }
}

pub fn set_password(
  req: Request,
  auth_session_id: Id(AuthSession),
  ctx: Ctx,
) -> Response {
  use update_session <- guard.require_verified(req, auth_session_id, ctx)
  use formdata <- wisp.require_form(req)

  let raw_form =
    password_update_form.set_password() |> form.add_values(formdata.values)

  use input <- web.require_ok(
    form.run(raw_form)
    |> result.map_error(fn(form) {
      form
      |> view.set_password_form(update_session.email)
      |> web.html_response(422)
    }),
  )

  case password_update.set_password(ctx.db, update_session, input.password) {
    Ok(Nil) ->
      web.redirect(req, "/account")
      |> cookies.clear(req, cookies.PasswordUpdate)
    Error(password_update.UpdateSessionNoLongerValid) ->
      web.redirect(req, "/account")
      |> cookies.clear(req, cookies.PasswordUpdate)
    Error(password_update.SetPasswordDatabaseFailure(error)) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      raw_form
      |> form.add_error("root", form.CustomError("Please try again."))
      |> view.set_password_form(update_session.email)
      |> web.html_response(500)
    }
  }
}

pub fn cancel(
  req: Request,
  auth_session_id: Id(AuthSession),
  ctx: Ctx,
) -> Response {
  use update_session <- guard.require(req, auth_session_id, ctx)

  case password_update.cancel(ctx.db, update_session) {
    Ok(Nil) ->
      web.redirect(req, "/account")
      |> cookies.clear(req, cookies.PasswordUpdate)
    Error(error) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      let message =
        form.CustomError("Could not cancel password update. Please try again.")
      let body = case option.is_some(update_session.user_identity_verified_at) {
        True ->
          password_update_form.set_password()
          |> form.add_error("root", message)
          |> view.set_password_form(update_session.email)
        False ->
          password_update_form.verify_password()
          |> form.add_error("root", message)
          |> view.verify_password_form(update_session.email)
      }
      body |> web.html_response(500)
    }
  }
}
