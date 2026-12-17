import formal/form
import gleam/option
import gleam/result
import gleam/string
import gym_graphs/ctx.{type Ctx}
import gym_graphs/identity/email
import gym_graphs/identity/session
import gym_graphs/identity/sign_up
import gym_graphs/web/cookies
import gym_graphs/web/sign_up/form as sign_up_form
import gym_graphs/web/sign_up/guard
import gym_graphs/web/sign_up/view
import gym_graphs/web/web
import wisp.{type Request, type Response}

pub fn view_start_page() -> Response {
  sign_up_form.start()
  |> view.register_form()
  |> view.register_page()
  |> web.document_response(200)
}

pub fn start(req: Request, ctx: Ctx) -> Response {
  use formdata <- wisp.require_form(req)

  let raw_form =
    sign_up_form.start()
    |> form.add_values(formdata.values)

  use input <- web.require_ok(
    form.run(raw_form)
    |> result.map_error(fn(form) {
      form |> view.register_form() |> web.html_response(422)
    }),
  )

  let sign_up_token =
    sign_up.start(ctx.db, ctx.mailer, input.email)
    |> result.map(session.encoded_token_to_string)

  case sign_up_token {
    Ok(token) ->
      web.redirect(req, to: "/sign-up/verify-email-address")
      |> cookies.set(req, cookies.SignUp, token)
    Error(sign_up.EmailAlreadyUsed) ->
      raw_form
      |> form.add_error("root", form.CustomError("Email already taken."))
      |> view.register_form()
      |> web.html_response(409)
    Error(sign_up.DatabaseError(error)) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      raw_form
      |> form.add_error("root", form.CustomError("Something went wrong."))
      |> view.register_form()
      |> web.html_response(500)
    }
    Error(sign_up.MailError(error)) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      raw_form
      |> form.add_error("root", form.CustomError("Something went wrong."))
      |> view.register_form()
      |> web.html_response(500)
    }
  }
}

pub fn view_verify_email_page(req: Request, ctx: Ctx) -> Response {
  use _sign_up_session <- guard.require_unverified(req, ctx)

  sign_up_form.verify_email()
  |> view.verify_email_form(option.None)
  |> view.verify_email_page()
  |> web.document_response(200)
}

pub fn verify_email(req: Request, ctx: Ctx) -> Response {
  use sign_up_session <- guard.require_unverified(req, ctx)

  use formdata <- wisp.require_form(req)

  let raw_form =
    sign_up_form.verify_email()
    |> form.add_values(formdata.values)

  use input <- web.require_ok(
    form.run(raw_form)
    |> result.map_error(fn(form) {
      form |> view.verify_email_form(option.None) |> web.html_response(422)
    }),
  )

  case sign_up.verify_email(sign_up_session, input.code, ctx.db) {
    Ok(Nil) -> web.redirect(req, "/sign-up/set-password")
    Error(sign_up.InvalidCode) ->
      raw_form
      |> form.add_error(
        "root",
        form.CustomError("The verification code you entered is incorrect."),
      )
      |> view.verify_email_form(option.None)
      |> web.html_response(422)
    Error(sign_up.SessionNoLongerValid) ->
      web.redirect(req, "/sign-up")
      |> cookies.clear(req, cookies.SignUp)
    Error(sign_up.VerifyEmailDatabaseFailure(error)) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))

      raw_form
      |> form.add_error("root", form.CustomError("Something went wrong."))
      |> view.verify_email_form(option.None)
      |> web.html_response(500)
    }
  }
}

pub fn resend(req: Request, ctx: Ctx) -> Response {
  use sign_up_session <- guard.require(req, ctx)

  case sign_up.resend(sign_up_session, ctx.mailer) {
    Ok(Nil) ->
      sign_up_form.verify_email()
      |> view.verify_email_form(option.Some(
        "A new verification code has been sent to your email address.",
      ))
      |> web.html_response(200)
    Error(error) -> {
      wisp.log_error("sign up: resend verify email: " <> string.inspect(error))
      sign_up_form.verify_email()
      |> form.add_error("root", form.CustomError("Something went wrong."))
      |> view.verify_email_form(option.None)
      |> web.html_response(500)
    }
  }
}

pub fn cancel(req: Request, ctx: Ctx) -> Response {
  use sign_up_session <- guard.require(req, ctx)

  case sign_up.cancel(sign_up_session.id, ctx.db) {
    Ok(Nil) ->
      web.redirect(req, "/sign-up") |> cookies.clear(req, cookies.SignUp)
    Error(error) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))

      let is_verified =
        option.is_some(sign_up_session.email_address_verified_at)

      let form = case is_verified {
        True ->
          sign_up_form.set_password()
          |> form.add_error("root", form.CustomError("Something went wrong."))
          |> view.set_password_form()
        False ->
          sign_up_form.verify_email()
          |> form.add_error("root", form.CustomError("Something went wrong."))
          |> view.verify_email_form(option.None)
      }

      form |> web.html_response(500)
    }
  }
}

pub fn view_set_password_page(req: Request, ctx: Ctx) -> Response {
  use sign_up_session <- guard.require_verified(req, ctx)

  sign_up_form.set_password()
  |> form.add_string("email", email.to_string(sign_up_session.email))
  |> view.set_password_form()
  |> view.set_password_page()
  |> web.document_response(200)
}

pub fn set_password(req: Request, ctx: Ctx) -> Response {
  use sign_up_session <- guard.require_verified(req, ctx)

  use formdata <- wisp.require_form(req)

  let raw_form =
    sign_up_form.set_password()
    |> form.add_values(formdata.values)

  use input <- web.require_ok(
    form.run(raw_form)
    |> result.map_error(fn(form) {
      form |> view.set_password_form() |> web.html_response(422)
    }),
  )

  let auth_token =
    sign_up.set_password(sign_up_session, input.password, ctx.db)
    |> result.map(session.encoded_token_to_string)

  case auth_token {
    Ok(token) ->
      web.redirect(req, "/exercises")
      |> cookies.clear(req, cookies.SignUp)
      |> cookies.set(req, cookies.Auth, token)
    Error(sign_up.SignUpSessionNoLongerValid) ->
      web.redirect(req, "/sign-up")
      |> cookies.clear(req, cookies.SignUp)
    Error(sign_up.SetPasswordDatabaseFailure(error)) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      raw_form
      |> form.add_error("root", form.CustomError("Something went wrong"))
      |> view.set_password_form()
      |> web.html_response(500)
    }
  }
}
