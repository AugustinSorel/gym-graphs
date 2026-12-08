import formal/form
import gleam/result
import gleam/string
import gym_graphs/ctx.{type Ctx}
import gym_graphs/identity/session
import gym_graphs/identity/sign_up
import gym_graphs/web/cookies
import gym_graphs/web/forms/sign_up_form
import gym_graphs/web/middleware
import gym_graphs/web/views/sign_up_view
import lustre/element
import wisp

pub fn view_start_page() {
  sign_up_form.start()
  |> sign_up_view.register_form()
  |> sign_up_view.register_page()
  |> element.to_string()
  |> wisp.html_response(200)
}

pub fn start(req: wisp.Request, ctx: Ctx) {
  use formdata <- wisp.require_form(req)

  use input <- middleware.require_ok(
    sign_up_form.start()
    |> form.add_values(formdata.values)
    |> form.run()
    |> result.map_error(fn(form) {
      form
      |> sign_up_view.register_form
      |> element.to_string
      |> wisp.html_response(422)
    }),
  )

  case sign_up.start(ctx.db, ctx.mailer, input.email_address) {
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
      sign_up_form.start()
      |> form.add_values(formdata.values)
      |> form.add_error(
        "root",
        form.CustomError("Email address already taken."),
      )
      |> sign_up_view.register_form()
      |> element.to_string()
      |> wisp.html_response(409)
    Error(sign_up.DatabaseError(error)) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      sign_up_form.start()
      |> form.add_values(formdata.values)
      |> form.add_error("root", form.CustomError("Something went wrong."))
      |> sign_up_view.register_form()
      |> element.to_string()
      |> wisp.html_response(500)
    }
    Error(sign_up.MailError(error)) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      sign_up_form.start()
      |> form.add_values(formdata.values)
      |> form.add_error("root", form.CustomError("Something went wrong."))
      |> sign_up_view.register_form()
      |> element.to_string()
      |> wisp.html_response(500)
    }
  }
}
