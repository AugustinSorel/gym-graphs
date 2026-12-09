import formal/form
import gleam/result
import gleam/string
import gym_graphs/ctx.{type Ctx}
import gym_graphs/id.{type Id}
import gym_graphs/identity/auth.{type AuthSession}
import gym_graphs/identity/session
import gym_graphs/web/auth/form as auth_form
import gym_graphs/web/auth/view
import gym_graphs/web/cookies
import gym_graphs/web/web
import wisp.{type Request}

pub fn view_sign_in_page() {
  auth_form.sign_in()
  |> view.sign_in_form()
  |> view.sign_in_page()
  |> web.html_response(200)
}

pub fn sign_in(req: Request, ctx: Ctx) {
  use formdata <- wisp.require_form(req)

  let raw_form =
    auth_form.sign_in()
    |> form.add_values(formdata.values)

  use input <- web.require_ok(
    form.run(raw_form)
    |> result.map_error(fn(form) {
      form |> view.sign_in_form() |> web.html_response(422)
    }),
  )

  let auth_token =
    auth.sign_in(input.email, input.password, ctx.db)
    |> result.map(session.encoded_token_to_string)

  case auth_token {
    Ok(token) -> {
      web.redirect(req, "/exercises")
      |> cookies.set(req, cookies.Auth, token)
    }
    Error(auth.InvalidCredentials) ->
      auth_form.sign_in()
      |> form.add_values(formdata.values)
      |> form.add_error("root", form.CustomError("Invalid email or password."))
      |> view.sign_in_form()
      |> web.html_response(401)
    Error(auth.SignInDbError(error)) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      auth_form.sign_in()
      |> form.add_values(formdata.values)
      |> form.add_error("root", form.CustomError("Something went wrong."))
      |> view.sign_in_form()
      |> web.html_response(500)
    }
  }
}

pub fn sign_out(req: Request, auth_session_id: Id(AuthSession), ctx: Ctx) {
  case auth.sign_out(auth_session_id, ctx.db) {
    Ok(Nil) ->
      web.redirect(req, "/sign-in")
      |> cookies.clear(req, cookies.Auth)
    Error(error) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      wisp.internal_server_error()
    }
  }
}
