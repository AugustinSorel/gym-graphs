import formal/form
import gleam/int
import gleam/list
import gleam/option
import gleam/result
import gleam/string
import gym_graphs/ctx.{type Ctx}
import gym_graphs/id.{type Id}
import gym_graphs/identity/account
import gym_graphs/identity/session.{type AuthSession}
import gym_graphs/web/account/form as account_form
import gym_graphs/web/account/view
import gym_graphs/web/cookies
import gym_graphs/web/web
import gym_graphs/workout/tag
import wisp.{type Request}

pub fn view_page(req: Request, auth_session_id: Id(AuthSession), ctx: Ctx) {
  let res = {
    use profile <- result.try({
      account.profile_for_session(ctx.db, auth_session_id)
    })

    use tags <- result.try(tag.for_session(ctx.db, auth_session_id, option.None))

    Ok(#(profile, tags))
  }

  case res {
    Ok(#(option.Some(profile), tags)) ->
      view.page(profile, tags) |> web.document_response(200)
    Ok(#(option.None, _)) ->
      web.redirect(req, "/sign-in") |> cookies.clear(req, cookies.Auth)
    Error(error) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      wisp.internal_server_error()
    }
  }
}

pub fn tags_page(req: Request, auth_session_id: Id(AuthSession), ctx: Ctx) {
  let cursor = {
    use raw_id <- result.try(list.key_find(wisp.get_query(req), "cursor"))
    use name <- result.try(list.key_find(wisp.get_query(req), "after_name"))
    use tag_id <- result.try(int.parse(raw_id))

    Ok(tag.Cursor(name, id.from_int(tag_id)))
  }

  use cursor <- web.require_ok(
    cursor
    |> result.map_error(fn(_) {
      view.tags_error("Invalid tags cursor.") |> web.html_response(400)
    }),
  )

  case tag.for_session(ctx.db, auth_session_id, option.Some(cursor)) {
    Ok(tags) -> view.tags_rows(tags) |> web.html_response(200)
    Error(error) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      view.tags_error("Could not load tags.") |> web.html_response(500)
    }
  }
}

pub fn view_edit_name_page(
  req: Request,
  auth_session_id: Id(AuthSession),
  ctx: Ctx,
) {
  case account.profile_for_session(ctx.db, auth_session_id) {
    Ok(option.Some(profile)) ->
      account_form.edit_name()
      |> form.add_values([#("name", account.name_to_string(profile.name))])
      |> view.edit_name_page()
      |> web.document_response(200)
    Ok(option.None) ->
      web.redirect(req, "/sign-in") |> cookies.clear(req, cookies.Auth)
    Error(error) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      wisp.internal_server_error()
    }
  }
}

pub fn update_weight_unit(
  req: Request,
  auth_session_id: Id(AuthSession),
  ctx: Ctx,
) {
  use formdata <- wisp.require_form(req)

  let raw_form = account_form.weight_unit() |> form.add_values(formdata.values)

  use unit <- web.require_ok(
    form.run(raw_form)
    |> result.map_error(fn(form) {
      form |> view.weight_unit_form() |> web.html_response(422)
    }),
  )

  case account.update_weight_unit(ctx.db, auth_session_id, unit) {
    Ok(Nil) -> {
      raw_form
      |> view.weight_unit_form()
      |> web.html_response(200)
    }
    Error(account.AuthSessionNotFound) -> {
      web.redirect(req, "/sign-in")
      |> cookies.clear(req, cookies.Auth)
    }
    Error(account.AccountDbError(error)) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      raw_form
      |> form.add_error("root", form.CustomError("Changes were not saved."))
      |> view.weight_unit_form()
      |> web.html_response(500)
    }
  }
}

pub fn update_one_rep_max_algorithm(
  req: Request,
  auth_session_id: Id(AuthSession),
  ctx: Ctx,
) {
  use formdata <- wisp.require_form(req)
  let raw_form =
    account_form.one_rep_max_algorithm() |> form.add_values(formdata.values)

  use algorithm <- web.require_ok(
    form.run(raw_form)
    |> result.map_error(fn(form) {
      form |> view.one_rep_max_algorithm_form() |> web.html_response(422)
    }),
  )

  case
    account.update_one_rep_max_algorithm(ctx.db, auth_session_id, algorithm)
  {
    Ok(Nil) -> {
      raw_form
      |> view.one_rep_max_algorithm_form()
      |> web.html_response(200)
    }
    Error(account.AuthSessionNotFound) -> {
      web.redirect(req, "/sign-in")
      |> cookies.clear(req, cookies.Auth)
    }
    Error(account.AccountDbError(error)) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      raw_form
      |> form.add_error("root", form.CustomError("Changes were not saved."))
      |> view.one_rep_max_algorithm_form()
      |> web.html_response(500)
    }
  }
}

pub fn update_name(req: Request, auth_session_id: Id(AuthSession), ctx: Ctx) {
  use formdata <- wisp.require_form(req)

  let raw_form = account_form.edit_name() |> form.add_values(formdata.values)
  use name <- web.require_ok(
    form.run(raw_form)
    |> result.map_error(fn(form) {
      form
      |> view.edit_name_form()
      |> web.html_response(422)
    }),
  )

  case account.update_name(ctx.db, auth_session_id, name) {
    Ok(Nil) -> web.redirect(req, "/account")
    Error(account.AuthSessionNotFound) ->
      web.redirect(req, "/sign-in") |> cookies.clear(req, cookies.Auth)
    Error(account.AccountDbError(error)) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      raw_form
      |> form.add_error("root", form.CustomError("Please try again."))
      |> view.edit_name_form()
      |> web.html_response(500)
    }
  }
}
