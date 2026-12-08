import formal/form.{type Form}
import gleam/string
import gym_graphs/ctx.{type Ctx}
import gym_graphs/identity/session
import gym_graphs/identity/sign_up
import gym_graphs/web/cookies
import gym_graphs/web/sign_up/form as sign_up_form
import gym_graphs/web/sign_up/view
import lustre/element
import wisp

pub fn view_start_page() -> wisp.Response {
  sign_up_form.start()
  |> view.register_form()
  |> view.register_page()
  |> element.to_string()
  |> wisp.html_response(200)
}

pub fn start(req: wisp.Request, ctx: Ctx) -> wisp.Response {
  use formdata <- wisp.require_form(req)

  let populated_form =
    sign_up_form.start()
    |> form.add_values(formdata.values)

  case form.run(populated_form) {
    Error(form) ->
      form
      |> view.register_form()
      |> element.to_string()
      |> wisp.html_response(422)

    Ok(input) -> {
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
          populated_form
          |> form.add_error("root", form.CustomError("Email already taken."))
          |> view.register_form()
          |> element.to_string()
          |> wisp.html_response(409)
        Error(sign_up.DatabaseError(error)) -> {
          wisp.log_error(req.path <> " " <> string.inspect(error))
          populated_form
          |> form.add_error("root", form.CustomError("Something went wrong."))
          |> view.register_form()
          |> element.to_string()
          |> wisp.html_response(500)
        }
        Error(sign_up.MailError(error)) -> {
          wisp.log_error(req.path <> " " <> string.inspect(error))
          populated_form
          |> form.add_error("root", form.CustomError("Something went wrong."))
          |> view.register_form()
          |> element.to_string()
          |> wisp.html_response(500)
        }
      }
    }
  }
}
