import formal/form
import gleam/http/request
import gleam/int
import gleam/option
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
  |> view.page()
  |> web.document_response(200)
}

pub fn view_edit_name_page(
  req: Request,
  auth_session_id: Id(AuthSession),
  raw_tag_id: String,
  ctx: Ctx,
) {
  use tag_id <- web.require_ok(
    int.parse(raw_tag_id)
    |> result.map(id.from_int)
    |> result.map_error(fn(_) {
      view.tag_not_found_page() |> web.document_response(404)
    }),
  )

  case tag.get_for_session(ctx.db, auth_session_id, tag_id) {
    Ok(tag) ->
      tag_form.create()
      |> form.add_values([#("name", tag.name)])
      |> view.edit_name_form(tag.id)
      |> view.page()
      |> web.document_response(200)
    Error(tag.TagNotFound) ->
      view.tag_not_found_page() |> web.document_response(404)
    Error(tag.GetTagDbError(error)) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      wisp.internal_server_error()
    }
  }
}

pub fn view_confirm_delete_page(
  req: Request,
  auth_session_id: Id(AuthSession),
  raw_tag_id: String,
  ctx: Ctx,
) {
  use tag_id <- web.require_ok(
    int.parse(raw_tag_id)
    |> result.map(id.from_int)
    |> result.map_error(fn(_) {
      view.tag_not_found_page() |> web.document_response(404)
    }),
  )

  case tag.get_for_session(ctx.db, auth_session_id, tag_id) {
    Ok(tag) ->
      tag
      |> view.confirm_delete_form(option.None)
      |> view.page()
      |> web.document_response(200)
    Error(tag.TagNotFound) ->
      view.tag_not_found_page() |> web.document_response(404)
    Error(tag.GetTagDbError(error)) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      wisp.internal_server_error()
    }
  }
}

pub fn rename(
  req: Request,
  auth_session_id: Id(AuthSession),
  raw_tag_id: String,
  ctx: Ctx,
) {
  use tag_id <- web.require_ok(
    int.parse(raw_tag_id)
    |> result.map(id.from_int)
    |> result.map_error(fn(_) {
      view.tag_not_found_page() |> web.document_response(404)
    }),
  )
  use formdata <- wisp.require_form(req)

  let raw_form = tag_form.create() |> form.add_values(formdata.values)
  use name <- web.require_ok(
    form.run(raw_form)
    |> result.map_error(fn(form) {
      form
      |> view.edit_name_form(tag_id)
      |> web.html_response(422)
    }),
  )

  case tag.rename(ctx.db, auth_session_id, tag_id, name) {
    Ok(Nil) -> web.redirect(req, "/account")
    Error(tag.RenameTagNotFound) ->
      view.tag_not_found_page() |> web.document_response(404)
    Error(tag.RenameTagNameAlreadyExists) ->
      raw_form
      |> form.add_error(
        "name",
        form.CustomError("A tag with this name already exists."),
      )
      |> view.edit_name_form(tag_id)
      |> web.html_response(422)
    Error(tag.RenameTagDbError(error)) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      raw_form
      |> form.add_error("root", form.CustomError("Please try again."))
      |> view.edit_name_form(tag_id)
      |> web.html_response(500)
    }
  }
}

pub fn delete(
  req: Request,
  auth_session_id: Id(AuthSession),
  raw_tag_id: String,
  ctx: Ctx,
) {
  use tag_id <- web.require_ok(
    int.parse(raw_tag_id)
    |> result.map(id.from_int)
    |> result.map_error(fn(_) {
      view.tag_not_found_page() |> web.document_response(404)
    }),
  )

  use owned_tag <- web.require_ok(
    tag.get_for_session(ctx.db, auth_session_id, tag_id)
    |> result.map_error(fn(error) {
      case error {
        tag.TagNotFound ->
          view.tag_not_found_page() |> web.document_response(404)
        tag.GetTagDbError(error) -> {
          wisp.log_error(req.path <> " " <> string.inspect(error))
          wisp.internal_server_error()
        }
      }
    }),
  )

  case tag.delete(ctx.db, auth_session_id, tag_id) {
    Ok(Nil) -> web.redirect(req, "/account")
    Error(tag.DeleteTagNotFound) ->
      view.tag_not_found_page() |> web.document_response(404)
    Error(tag.DeleteTagDbError(error)) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      let content =
        view.confirm_delete_form(owned_tag, option.Some("Please try again."))
      case request.get_header(req, "hx-request") {
        Ok(_) -> content |> web.html_response(500)
        Error(_) -> content |> view.page() |> web.document_response(500)
      }
    }
  }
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
