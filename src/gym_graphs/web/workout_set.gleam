import gleam/float
import gleam/http/request
import gleam/int
import gleam/list
import gleam/option.{None, Some}
import gleam/result
import gleam/string
import gleam/time/timestamp
import gym_graphs/ctx.{type Ctx}
import gym_graphs/id.{type Id}
import gym_graphs/identity/account
import gym_graphs/identity/session.{type AuthSession}
import gym_graphs/web/cookies
import gym_graphs/web/web
import gym_graphs/web/workout_set/form
import gym_graphs/web/workout_set/view
import gym_graphs/weight
import gym_graphs/workout/exercise
import gym_graphs/workout/workout_set
import wisp.{type Request}

pub fn view_new_page(
  req: Request,
  session_id: Id(AuthSession),
  raw_id: String,
  ctx: Ctx,
) {
  use exercise_id <- web.require_ok(parse_id(raw_id))

  use profile <- web.require_ok(load_profile(req, session_id, exercise_id, ctx))

  use row <- web.require_ok(
    prefilled_row(ctx, session_id, exercise_id, profile.weight_unit)
    |> result.map_error(fn(error) {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      view.error_page("Could not load recent sets. Please try again.")
      |> web.document_response(500)
    }),
  )
  view.page(form.SetsForm([row], None), exercise_id, profile.weight_unit)
  |> web.document_response(200)
}

pub fn view_new_row(
  req: Request,
  session_id: Id(AuthSession),
  raw_id: String,
  ctx: Ctx,
) {
  use exercise_id <- web.require_ok(parse_id(raw_id))

  use Nil <- web.require_ok(
    load_profile(req, session_id, exercise_id, ctx) |> result.replace(Nil),
  )

  use index <- web.require_ok(
    list.key_find(wisp.get_query(req), "index")
    |> result.try(int.parse)
    |> result.map_error(fn(_) { wisp.bad_request("Invalid set index.") }),
  )

  use unit <- web.require_ok(
    parse_unit(wisp.get_query(req))
    |> result.map_error(fn(_) { wisp.bad_request("Invalid weight unit.") }),
  )

  case prefilled_row(ctx, session_id, exercise_id, unit) {
    Ok(row) -> view.set_row(index, row, unit) |> web.html_response(200)
    Error(error) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      wisp.internal_server_error()
    }
  }
}

pub fn create(
  req: Request,
  session_id: Id(AuthSession),
  raw_id: String,
  ctx: Ctx,
) {
  use exercise_id <- web.require_ok(parse_id(raw_id))
  use profile <- web.require_ok(load_profile(req, session_id, exercise_id, ctx))
  use formdata <- wisp.require_form(req)
  let parsed_unit = parse_unit(formdata.values)
  let unit = result.unwrap(parsed_unit, profile.weight_unit)
  let validation = form.validate(formdata.values, unit)
  let submitted = case validation {
    Ok(#(_, form)) -> form
    Error(form) -> form
  }

  use _unit <- web.require_ok(
    parsed_unit
    |> result.map_error(fn(_) {
      form.SetsForm(
        ..submitted,
        error: Some("Invalid weight unit. Reload this page and try again."),
      )
      |> form_response(req, _, exercise_id, unit, 422)
    }),
  )

  use validated <- web.require_ok(
    validation
    |> result.map_error(fn(form) {
      form_response(req, form, exercise_id, unit, 422)
    }),
  )

  case workout_set.create(ctx.db, session_id, exercise_id, validated.0) {
    Ok(Nil) ->
      web.redirect(req, "/exercises/" <> int.to_string(id.to_int(exercise_id)))
    Error(workout_set.CreateExerciseNotFound) -> wisp.not_found()
    Error(workout_set.CreateDbError(error)) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      form.SetsForm(
        ..submitted,
        error: Some("Could not save your sets. Please try again."),
      )
      |> form_response(req, _, exercise_id, unit, 500)
    }
  }
}

pub fn view_edit_page(
  req: Request,
  session_id: Id(AuthSession),
  raw_exercise_id: String,
  raw_set_id: String,
  ctx: Ctx,
) {
  use exercise_id <- web.require_ok(parse_id(raw_exercise_id))
  use set_id <- web.require_ok(parse_id(raw_set_id))
  use profile <- web.require_ok(load_profile(req, session_id, exercise_id, ctx))
  use set <- web.require_ok(load_set(req, ctx, session_id, exercise_id, set_id))
  view.edit_page(
    form.edit_prefilled(set, profile.weight_unit),
    exercise_id,
    set_id,
    profile.weight_unit,
  )
  |> web.document_response(200)
}

pub fn update(
  req: Request,
  session_id: Id(AuthSession),
  raw_exercise_id: String,
  raw_set_id: String,
  ctx: Ctx,
) {
  use exercise_id <- web.require_ok(parse_id(raw_exercise_id))
  use set_id <- web.require_ok(parse_id(raw_set_id))
  use profile <- web.require_ok(load_profile(req, session_id, exercise_id, ctx))
  use set <- web.require_ok(load_set(req, ctx, session_id, exercise_id, set_id))
  use formdata <- wisp.require_form(req)
  let parsed_unit = parse_unit(formdata.values)
  let unit = result.unwrap(parsed_unit, profile.weight_unit)
  let validation = form.validate_edit(formdata.values, unit)
  let submitted = case validation {
    Ok(#(_, _, form)) -> form
    Error(form) -> form
  }
  use _unit <- web.require_ok(
    parsed_unit
    |> result.map_error(fn(_) {
      form.EditForm(
        ..submitted,
        error: Some("Invalid weight unit. Reload this page and try again."),
      )
      |> edit_response(req, _, exercise_id, set_id, unit, 422)
    }),
  )
  use validated <- web.require_ok(
    validation
    |> result.map_error(fn(form) {
      edit_response(req, form, exercise_id, set_id, unit, 422)
    }),
  )
  // HTML date/time inputs support milliseconds, not PostgreSQL's microseconds.
  let #(seconds, nanoseconds) =
    timestamp.to_unix_seconds_and_nanoseconds(set.done_at)
  let displayed_date =
    timestamp.from_unix_seconds_and_nanoseconds(
      seconds,
      nanoseconds / 1_000_000 * 1_000_000,
    )
  let done_at = case validated.1 == displayed_date {
    True -> set.done_at
    False -> validated.1
  }
  case
    workout_set.update(
      ctx.db,
      session_id,
      exercise_id,
      set_id,
      validated.0,
      done_at,
    )
  {
    Ok(Nil) ->
      web.redirect(req, "/exercises/" <> int.to_string(id.to_int(exercise_id)))
    Error(workout_set.UpdateSetNotFound) -> wisp.not_found()
    Error(workout_set.UpdateDbError(error)) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      form.EditForm(
        ..submitted,
        error: Some("Could not save your set. Please try again."),
      )
      |> edit_response(req, _, exercise_id, set_id, unit, 500)
    }
  }
}

pub fn view_confirm_delete_page(
  req: Request,
  session_id: Id(AuthSession),
  raw_exercise_id: String,
  raw_set_id: String,
  ctx: Ctx,
) {
  use exercise_id <- web.require_ok(parse_id(raw_exercise_id))
  use set_id <- web.require_ok(parse_id(raw_set_id))
  use _set <- web.require_ok(load_set(req, ctx, session_id, exercise_id, set_id))
  view.confirm_delete_page(exercise_id, set_id, None)
  |> web.document_response(200)
}

pub fn delete(
  req: Request,
  session_id: Id(AuthSession),
  raw_exercise_id: String,
  raw_set_id: String,
  ctx: Ctx,
) {
  use exercise_id <- web.require_ok(parse_id(raw_exercise_id))
  use set_id <- web.require_ok(parse_id(raw_set_id))
  case workout_set.delete(ctx.db, session_id, exercise_id, set_id) {
    Ok(Nil) ->
      web.redirect(req, "/exercises/" <> int.to_string(id.to_int(exercise_id)))
    Error(workout_set.DeleteSetNotFound) -> wisp.not_found()
    Error(workout_set.DeleteDbError(error)) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      let message = Some("Could not remove your set. Please try again.")
      case request.get_header(req, "hx-request") {
        Ok("true") ->
          view.confirm_delete_form(exercise_id, set_id, message)
          |> web.html_response(500)
        _ ->
          view.confirm_delete_page(exercise_id, set_id, message)
          |> web.document_response(500)
      }
    }
  }
}

fn load_set(req: Request, ctx: Ctx, session_id, exercise_id, set_id) {
  workout_set.get_for_session(ctx.db, session_id, exercise_id, set_id)
  |> result.map_error(fn(error) {
    case error {
      workout_set.SetNotFound -> wisp.not_found()
      workout_set.GetDbError(error) -> {
        wisp.log_error(req.path <> " " <> string.inspect(error))
        wisp.internal_server_error()
      }
    }
  })
}

fn edit_response(req, form, exercise_id, set_id, unit, status) {
  case request.get_header(req, "hx-request") {
    Ok("true") ->
      view.edit_form(form, exercise_id, set_id, unit)
      |> web.html_response(status)
    _ ->
      view.edit_page(form, exercise_id, set_id, unit)
      |> web.document_response(status)
  }
}

fn parse_id(raw_id: String) {
  int.parse(raw_id)
  |> result.map_error(fn(_) { wisp.not_found() })
  |> result.try(fn(value) {
    case value > 0 && value <= 2_147_483_647 {
      True -> Ok(id.from_int(value))
      False -> Error(wisp.not_found())
    }
  })
}

fn parse_unit(values: List(#(String, String))) {
  case list.key_filter(values, "weight_unit") {
    ["kg"] -> Ok(weight.Kg)
    ["lbs"] -> Ok(weight.Lbs)
    _ -> Error(Nil)
  }
}

fn load_profile(req: Request, session_id, exercise_id, ctx: Ctx) {
  use Nil <- result.try(
    exercise.get_for_session(ctx.db, session_id, exercise_id)
    |> result.replace(Nil)
    |> result.map_error(fn(error) {
      case error {
        exercise.ExerciseNotFound -> wisp.not_found()
        exercise.GetExerciseDbError(error) -> {
          wisp.log_error(req.path <> " " <> string.inspect(error))
          wisp.internal_server_error()
        }
      }
    }),
  )

  use profile <- result.try(
    account.profile_for_session(ctx.db, session_id)
    |> result.map_error(fn(error) {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      wisp.internal_server_error()
    }),
  )

  case profile {
    Some(profile) -> Ok(profile)
    None ->
      Error(web.redirect(req, "/sign-in") |> cookies.clear(req, cookies.Auth))
  }
}

fn prefilled_row(ctx: Ctx, session_id, exercise_id, unit) {
  use page <- result.try({
    workout_set.for_session(ctx.db, session_id, exercise_id, None)
  })

  let #(weight, repetitions) = case page.rows {
    [latest, ..] -> #(latest.weight, latest.repetitions)
    [] -> #(weight.from_grams(10_000), 1)
  }

  let rounded = float.round(weight.in_unit(weight, unit) *. 100.0)
  let displayed = float.to_string(int.to_float(rounded) /. 100.0)

  Ok(form.row(displayed, int.to_string(repetitions)))
}

fn form_response(req, form, exercise_id, unit, status) {
  case request.get_header(req, "hx-request") {
    Ok("true") ->
      view.set_form(form, exercise_id, unit) |> web.html_response(status)
    _ -> view.page(form, exercise_id, unit) |> web.document_response(status)
  }
}
