import formal/form
import gleam/result
import gleam/string
import gym_graphs/ctx.{type Ctx}
import gym_graphs/identity/session
import gym_graphs/identity/sign_up
import gym_graphs/web/cookies
import gym_graphs/web/sign_up/form as sign_up_form
import gym_graphs/web/sign_up/view
import gym_graphs/web/web
import wisp

pub fn view_start_page() -> wisp.Response {
  sign_up_form.start()
  |> view.register_form()
  |> view.register_page()
  |> web.html_response(200)
}

pub fn start(req: wisp.Request, ctx: Ctx) -> wisp.Response {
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

  case sign_up.start(ctx.db, ctx.mailer, input.email) {
    Ok(token) ->
      wisp.created()
      |> wisp.set_header("HX-Redirect", "/sign-up/verify-email-address")
      |> wisp.set_cookie(
        req,
        name: cookies.sign_up_session().name,
        value: session.encoded_token_to_string(token),
        security: wisp.Signed,
        max_age: cookies.sign_up_session().max_age,
      )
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
