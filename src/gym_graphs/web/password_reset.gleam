import formal/form
import gleam/option
import gleam/result
import gleam/string
import gym_graphs/ctx.{type Ctx}
import gym_graphs/identity/email
import gym_graphs/identity/password_reset
import gym_graphs/identity/session
import gym_graphs/web/cookies
import gym_graphs/web/password_reset/form as password_reset_form
import gym_graphs/web/password_reset/guard
import gym_graphs/web/password_reset/view
import gym_graphs/web/web
import wisp.{type Request, type Response}

pub fn view_start_page() {
  password_reset_form.start()
  |> view.start_form()
  |> view.start_page()
  |> web.document_response(200)
}

pub fn view_verify_email_code_page(req: Request, ctx: Ctx) -> Response {
  use _reset_session <- guard.require_unverified(req, ctx)

  password_reset_form.verify_email_code()
  |> view.verify_email_code_form()
  |> view.verify_email_code_page()
  |> web.document_response(200)
}

pub fn view_set_password_page(req: Request, ctx: Ctx) -> Response {
  use reset_session <- guard.require_verified(req, ctx)

  password_reset_form.set_password()
  |> form.add_string("email", email.to_string(reset_session.email))
  |> view.set_password_form()
  |> view.set_password_page()
  |> web.document_response(200)
}

pub fn start(req: Request, ctx: Ctx) -> Response {
  use formdata <- wisp.require_form(req)

  let raw_form = password_reset_form.start() |> form.add_values(formdata.values)

  use input <- web.require_ok(
    form.run(raw_form)
    |> result.map_error(fn(form) {
      form |> view.start_form() |> web.html_response(422)
    }),
  )

  let password_reset_token =
    password_reset.start(ctx.db, ctx.mailer, input.email)
    |> result.map(session.encoded_token_to_string)

  case password_reset_token {
    Ok(token) ->
      web.redirect(req, "/reset-password/verify-email-code")
      |> cookies.set(req, cookies.PasswordReset, token)
    Error(password_reset.UserNotFound) ->
      raw_form
      |> form.add_error("root", form.CustomError("Account not found"))
      |> view.start_form()
      |> web.html_response(404)
    Error(error) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      raw_form
      |> form.add_error("root", form.CustomError("Something went wrong."))
      |> view.start_form()
      |> web.html_response(500)
    }
  }
}

pub fn verify_email_code(req: Request, ctx: Ctx) -> Response {
  use reset_session <- guard.require_unverified(req, ctx)
  use formdata <- wisp.require_form(req)

  let raw_form =
    password_reset_form.verify_email_code()
    |> form.add_values(formdata.values)

  use input <- web.require_ok(
    form.run(raw_form)
    |> result.map_error(fn(form) {
      form |> view.verify_email_code_form() |> web.html_response(422)
    }),
  )

  case password_reset.verify_email_code(reset_session, input.code, ctx.db) {
    Ok(Nil) -> web.redirect(req, "/reset-password/set-new-password")
    Error(password_reset.InvalidCode) ->
      raw_form
      |> form.add_error(
        "root",
        form.CustomError("The verification code you entered is incorrect."),
      )
      |> view.verify_email_code_form()
      |> web.html_response(422)
    Error(password_reset.SessionNoLongerValid) ->
      web.redirect(req, "/reset-password")
      |> cookies.clear(req, cookies.PasswordReset)
    Error(password_reset.VerifyEmailCodeDatabaseFailure(error)) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      raw_form
      |> form.add_error("root", form.CustomError("Something went wrong."))
      |> view.verify_email_code_form()
      |> web.html_response(500)
    }
  }
}

pub fn cancel(req: Request, ctx: Ctx) -> Response {
  use reset_session <- guard.require(req, ctx)

  case password_reset.cancel(reset_session.id, ctx.db) {
    Ok(Nil) ->
      web.redirect(req, "/reset-password")
      |> cookies.clear(req, cookies.PasswordReset)
    Error(error) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      let form = case option.is_some(reset_session.user_identity_verified_at) {
        True ->
          password_reset_form.set_password()
          |> form.add_string("email", email.to_string(reset_session.email))
          |> form.add_error("root", form.CustomError("Something went wrong."))
          |> view.set_password_form()
        False ->
          password_reset_form.verify_email_code()
          |> form.add_error("root", form.CustomError("Something went wrong."))
          |> view.verify_email_code_form()
      }
      form |> web.html_response(500)
    }
  }
}

pub fn set_password(req: Request, ctx: Ctx) -> Response {
  use reset_session <- guard.require_verified(req, ctx)
  use formdata <- wisp.require_form(req)

  let raw_form =
    password_reset_form.set_password()
    |> form.add_values(formdata.values)
    |> form.add_string("email", email.to_string(reset_session.email))

  use input <- web.require_ok(
    form.run(raw_form)
    |> result.map_error(fn(form) {
      form |> view.set_password_form() |> web.html_response(422)
    }),
  )

  let password_reset_token =
    password_reset.set_password(reset_session, input.password, ctx.db)
    |> result.map(session.encoded_token_to_string)

  case password_reset_token {
    Ok(token) ->
      web.redirect(req, "/")
      |> cookies.clear(req, cookies.PasswordReset)
      |> cookies.set(req, cookies.Auth, token)
    Error(password_reset.ResetSessionNoLongerValid) ->
      web.redirect(req, "/reset-password")
      |> cookies.clear(req, cookies.PasswordReset)
    Error(password_reset.SetPasswordDatabaseFailure(error)) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      raw_form
      |> form.add_error("root", form.CustomError("Something went wrong."))
      |> view.set_password_form()
      |> web.html_response(500)
    }
  }
}
