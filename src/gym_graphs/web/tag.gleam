import formal/form
import gleam/result
import gleam/string
import gym_graphs/ctx.{type Ctx}
import gym_graphs/id.{type Id}
import gym_graphs/identity/session.{type AuthSession}
import gym_graphs/web/cookies
import gym_graphs/web/tag/form as tag_form
import gym_graphs/web/tag/view
import gym_graphs/web/web
import gym_graphs/workout/tag
import wisp.{type Request}

pub fn view_create_page() {
  tag_form.create()
  |> view.create_tag_form()
  |> view.create_tag_page()
  |> web.document_response(200)
}

pub fn create(req: Request, auth_session_id: Id(AuthSession), ctx: Ctx) {
  use formdata <- wisp.require_form(req)

  let raw_form = tag_form.create() |> form.add_values(formdata.values)
  use name <- web.require_ok(
    form.run(raw_form)
    |> result.map_error(fn(form) {
      form
      |> view.create_tag_form()
      |> web.html_response(422)
    }),
  )

  case tag.create(ctx.db, auth_session_id, name) {
    Ok(Nil) -> web.redirect(req, "/account")
    Error(tag.CreateTagSessionNotFound) ->
      web.redirect(req, "/sign-in") |> cookies.clear(req, cookies.Auth)
    Error(tag.TagNameAlreadyExists) ->
      raw_form
      |> form.add_error(
        "name",
        form.CustomError("A tag with this name already exists."),
      )
      |> view.create_tag_form()
      |> web.html_response(422)
    Error(tag.CreateTagDbError(error)) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      raw_form
      |> form.add_error("root", form.CustomError("Please try again."))
      |> view.create_tag_form()
      |> web.html_response(500)
    }
  }
}
