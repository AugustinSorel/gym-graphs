import formal/form
import gleam/http/request
import gleam/int
import gleam/list
import gleam/option
import gleam/result
import gleam/string
import gleam/time/timestamp
import gym_graphs/ctx.{type Ctx}
import gym_graphs/id.{type Id}
import gym_graphs/identity/account
import gym_graphs/identity/session.{type AuthSession}
import gym_graphs/web/cookies
import gym_graphs/web/exercise/form as exercise_form
import gym_graphs/web/exercise/view
import gym_graphs/web/web
import gym_graphs/workout/exercise
import gym_graphs/workout/tag
import gym_graphs/workout/workout_set
import wisp.{type Request}

pub fn view_page(req: Request, auth_session_id: Id(AuthSession), ctx: Ctx) {
  let filter_tag_ids = filter_tag_ids(req)

  let res = {
    use count <- result.try(exercise.count_for_session(ctx.db, auth_session_id))
    use tags <- result.try(tag.all_for_session(ctx.db, auth_session_id))
    use exercises <- result.try({
      exercise.for_session(ctx.db, auth_session_id, option.None, filter_tag_ids)
    })
    use profile <- result.try(account.profile_for_session(
      ctx.db,
      auth_session_id,
    ))

    Ok(#(count, tags, exercises, profile))
  }

  case res {
    Ok(#(count, tags, exercises, option.Some(profile))) ->
      case
        request.get_header(req, "hx-request") == Ok("true")
        && request.get_header(req, "hx-history-restore-request") != Ok("true")
      {
        True ->
          view.table(
            exercises,
            profile.weight_unit,
            profile.one_rep_max_algorithm,
          )
          |> web.html_response(200)
        False ->
          view.page(
            count,
            tags,
            exercises,
            profile.weight_unit,
            profile.one_rep_max_algorithm,
          )
          |> web.document_response(200)
      }
    Ok(#(_, _, _, option.None)) ->
      web.redirect(req, "/sign-in") |> cookies.clear(req, cookies.Auth)
    Error(error) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      wisp.internal_server_error()
    }
  }
}

pub fn rows_page(req: Request, auth_session_id: Id(AuthSession), ctx: Ctx) {
  let cursor = {
    use raw_id <- result.try(list.key_find(wisp.get_query(req), "cursor"))
    use name <- result.try(list.key_find(wisp.get_query(req), "after_name"))
    use exercise_id <- result.try(int.parse(raw_id))

    case exercise_id > 0 {
      True -> Ok(exercise.Cursor(name, id.from_int(exercise_id)))
      False -> Error(Nil)
    }
  }

  use cursor <- web.require_ok(
    cursor
    |> result.map_error(fn(_) {
      view.rows_error("Invalid exercises cursor.") |> web.html_response(400)
    }),
  )

  let res = {
    use exercises <- result.try({
      exercise.for_session(
        ctx.db,
        auth_session_id,
        option.Some(cursor),
        filter_tag_ids(req),
      )
    })

    use profile <- result.try({
      account.profile_for_session(ctx.db, auth_session_id)
    })

    Ok(#(exercises, profile))
  }

  case res {
    Ok(#(exercises, option.Some(profile))) ->
      view.rows(exercises, profile.weight_unit, profile.one_rep_max_algorithm)
      |> web.html_response(200)
    Ok(#(_, option.None)) ->
      web.redirect(req, "/sign-in") |> cookies.clear(req, cookies.Auth)
    Error(error) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      view.rows_error("Could not load exercises.") |> web.html_response(500)
    }
  }
}

pub fn filter_tag_ids(req: Request) -> List(Int) {
  wisp.get_query(req)
  |> list.filter_map(fn(pair) {
    let #(name, value) = pair

    case name {
      "filter_tag_ids" -> int.parse(value)
      _ -> Error(Nil)
    }
  })
  |> list.unique()
}

pub fn view_detail_page(
  req: Request,
  auth_session_id: Id(AuthSession),
  raw_id: String,
  ctx: Ctx,
) {
  use exercise_id <- web.require_ok(
    int.parse(raw_id)
    |> result.try(fn(value) {
      case value > 0 && value < 2_147_483_648 {
        True -> Ok(id.from_int(value))
        False -> Error(Nil)
      }
    })
    |> result.map_error(fn(_) { wisp.not_found() }),
  )

  use exercise <- web.require_ok(
    exercise.get_for_session(ctx.db, auth_session_id, exercise_id)
    |> result.map_error(fn(error) {
      case error {
        exercise.ExerciseNotFound -> wisp.not_found()
        exercise.GetExerciseDbError(error) -> {
          wisp.log_error(req.path <> " " <> string.inspect(error))
          view.detail_error_page() |> web.document_response(500)
        }
      }
    }),
  )

  use profile <- web.require_ok(
    account.profile_for_session(ctx.db, auth_session_id)
    |> result.map_error(fn(error) {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      view.detail_error_page() |> web.document_response(500)
    })
    |> result.try({
      option.to_result(
        _,
        web.redirect(req, "/sign-in") |> cookies.clear(req, cookies.Auth),
      )
    }),
  )

  let res = {
    use facts <- result.try({
      exercise.facts_for_session(
        ctx.db,
        auth_session_id,
        exercise_id,
        profile.one_rep_max_algorithm,
      )
    })

    use graph <- result.try({
      exercise.graph_for_session(
        ctx.db,
        auth_session_id,
        exercise_id,
        profile.one_rep_max_algorithm,
      )
    })

    use tags <- result.try(tag.all_for_session(ctx.db, auth_session_id))

    use sets <- result.try(workout_set.for_session(
      ctx.db,
      auth_session_id,
      exercise_id,
      option.None,
    ))

    use selected_tag_ids <- result.try({
      exercise.tags_for_session(ctx.db, auth_session_id, exercise_id)
    })

    Ok(#(facts, graph, tags, selected_tag_ids, sets))
  }

  case res {
    Ok(#(facts, graph, tags, selected_tag_ids, sets)) -> {
      view.detail_page(
        exercise,
        facts,
        graph,
        tags,
        selected_tag_ids,
        profile.weight_unit,
        sets,
        profile.one_rep_max_algorithm,
      )
      |> web.document_response(200)
    }
    Error(error) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      view.detail_error_page() |> web.document_response(500)
    }
  }
}

pub fn sets_page(
  req: Request,
  auth_session_id: Id(AuthSession),
  raw_id: String,
  ctx: Ctx,
) {
  use exercise_id <- web.require_ok(
    int.parse(raw_id)
    |> result.map(id.from_int)
    |> result.map_error(fn(_) { wisp.not_found() }),
  )

  use cursor <- web.require_ok(
    {
      use raw_time <- result.try(list.key_find(wisp.get_query(req), "cursor"))
      use raw_id <- result.try(list.key_find(wisp.get_query(req), "cursor_id"))
      use done_at <- result.try(
        timestamp.parse_rfc3339(raw_time) |> result.map_error(fn(_) { Nil }),
      )
      use set_id <- result.try(int.parse(raw_id))

      Ok(workout_set.Cursor(done_at, id.from_int(set_id)))
    }
    |> result.map_error(fn(_) {
      view.exercise_set_rows_error(
        exercise_id,
        option.None,
        "Invalid sets cursor. Reload this exercise.",
      )
      |> web.html_response(400)
    }),
  )

  use _exercise <- web.require_ok(
    exercise.get_for_session(ctx.db, auth_session_id, exercise_id)
    |> result.map_error(fn(error) {
      case error {
        exercise.ExerciseNotFound ->
          view.exercise_set_rows_error(
            exercise_id,
            option.None,
            "Exercise not found.",
          )
          |> web.html_response(404)
        exercise.GetExerciseDbError(error) -> {
          wisp.log_error(req.path <> " " <> string.inspect(error))
          view.exercise_set_rows_error(
            exercise_id,
            option.Some(cursor),
            "Could not load sets. Please try again.",
          )
          |> web.html_response(500)
        }
      }
    }),
  )

  let res = {
    use sets <- result.try({
      workout_set.for_session(
        ctx.db,
        auth_session_id,
        exercise_id,
        option.Some(cursor),
      )
    })

    use profile <- result.try({
      account.profile_for_session(ctx.db, auth_session_id)
    })

    Ok(#(sets, profile))
  }

  case res {
    Ok(#(sets, option.Some(profile))) ->
      view.exercise_set_rows(
        exercise_id,
        sets,
        profile.weight_unit,
        profile.one_rep_max_algorithm,
      )
      |> web.html_response(200)
    Ok(#(_, option.None)) ->
      web.redirect(req, "/sign-in") |> cookies.clear(req, cookies.Auth)
    Error(error) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      view.exercise_set_rows_error(
        exercise_id,
        option.Some(cursor),
        "Could not load sets. Please try again.",
      )
      |> web.html_response(500)
    }
  }
}

pub fn view_edit_name_page(
  req: Request,
  auth_session_id: Id(AuthSession),
  raw_id: String,
  ctx: Ctx,
) {
  use exercise_id <- web.require_ok(parse_exercise_id(raw_id))

  case exercise.get_for_session(ctx.db, auth_session_id, exercise_id) {
    Ok(details) ->
      exercise_form.rename()
      |> form.add_values([#("name", details.exercise.name)])
      |> view.edit_name_page(exercise_id)
      |> web.document_response(200)
    Error(exercise.ExerciseNotFound) -> wisp.not_found()
    Error(exercise.GetExerciseDbError(error)) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      wisp.internal_server_error()
    }
  }
}

pub fn rename(
  req: Request,
  auth_session_id: Id(AuthSession),
  raw_id: String,
  ctx: Ctx,
) {
  use exercise_id <- web.require_ok(parse_exercise_id(raw_id))
  use formdata <- wisp.require_form(req)

  let raw_form = exercise_form.rename() |> form.add_values(formdata.values)
  use name <- web.require_ok(
    form.run(raw_form)
    |> result.map_error(fn(form) {
      edit_name_response(req, form, exercise_id, 422)
    }),
  )

  case exercise.rename(ctx.db, auth_session_id, exercise_id, name) {
    Ok(Nil) ->
      web.redirect(req, "/exercises/" <> int.to_string(id.to_int(exercise_id)))
    Error(exercise.RenameExerciseNotFound) -> wisp.not_found()
    Error(exercise.RenameExerciseNameAlreadyExists) ->
      raw_form
      |> form.add_error(
        "name",
        form.CustomError("An exercise with this name already exists."),
      )
      |> edit_name_response(req, _, exercise_id, 422)
    Error(exercise.RenameExerciseDbError(error)) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      raw_form
      |> form.add_error("root", form.CustomError("Please try again."))
      |> edit_name_response(req, _, exercise_id, 500)
    }
  }
}

fn parse_exercise_id(raw_id: String) {
  int.parse(raw_id)
  |> result.try(fn(value) {
    case value > 0 && value < 2_147_483_648 {
      True -> Ok(id.from_int(value))
      False -> Error(Nil)
    }
  })
  |> result.map_error(fn(_) { wisp.not_found() })
}

pub fn view_confirm_delete_page(
  req: Request,
  auth_session_id: Id(AuthSession),
  raw_id: String,
  ctx: Ctx,
) {
  use exercise_id <- web.require_ok(parse_exercise_id(raw_id))

  case exercise.get_for_session(ctx.db, auth_session_id, exercise_id) {
    Ok(details) ->
      view.confirm_delete_page(details.exercise, option.None)
      |> web.document_response(200)
    Error(exercise.ExerciseNotFound) -> wisp.not_found()
    Error(exercise.GetExerciseDbError(error)) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      wisp.internal_server_error()
    }
  }
}

pub fn delete(
  req: Request,
  auth_session_id: Id(AuthSession),
  raw_id: String,
  ctx: Ctx,
) {
  use exercise_id <- web.require_ok(parse_exercise_id(raw_id))
  use details <- web.require_ok(
    exercise.get_for_session(ctx.db, auth_session_id, exercise_id)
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

  case exercise.delete(ctx.db, auth_session_id, exercise_id) {
    Ok(Nil) -> web.redirect(req, "/exercises")
    Error(exercise.DeleteExerciseNotFound) -> wisp.not_found()
    Error(exercise.DeleteExerciseDbError(error)) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      let message = option.Some("Please try again.")
      case request.get_header(req, "hx-request") {
        Ok(_) ->
          view.confirm_delete_form(details.exercise, message)
          |> web.html_response(500)
        Error(_) ->
          view.confirm_delete_page(details.exercise, message)
          |> web.document_response(500)
      }
    }
  }
}

fn edit_name_response(req, form, exercise_id, status) {
  case request.get_header(req, "hx-request") {
    Ok(_) -> view.edit_name_form(form, exercise_id) |> web.html_response(status)
    Error(_) ->
      view.edit_name_page(form, exercise_id) |> web.document_response(status)
  }
}

pub fn update_tags(
  req: Request,
  auth_session_id: Id(AuthSession),
  raw_id: String,
  ctx: Ctx,
) {
  use exercise_id <- web.require_ok(
    int.parse(raw_id)
    |> result.try(fn(value) {
      case value > 0 && value < 2_147_483_648 {
        True -> Ok(id.from_int(value))
        False -> Error(Nil)
      }
    })
    |> result.map_error(fn(_) { wisp.not_found() }),
  )

  use formdata <- wisp.require_form(req)

  use tags <- web.require_ok(
    tag.all_for_session(ctx.db, auth_session_id)
    |> result.map_error(fn(error) {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      wisp.internal_server_error()
    }),
  )

  use selected <- web.require_ok(
    exercise.tags_for_session(ctx.db, auth_session_id, exercise_id)
    |> result.map_error(fn(error) {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      wisp.internal_server_error()
    }),
  )

  use tag_ids <- web.require_ok(
    exercise_form.update_tags()
    |> form.add_values(formdata.values)
    |> form.run()
    |> result.map_error(fn(_) {
      view.exercise_tags_form(
        exercise_id,
        tags,
        selected,
        option.Some("Invalid tag selection. Please try again."),
      )
      |> web.html_response(422)
    }),
  )

  case exercise.update_tags(ctx.db, auth_session_id, exercise_id, tag_ids) {
    Ok(Nil) ->
      view.exercise_tags_form(exercise_id, tags, tag_ids, option.None)
      |> web.html_response(200)
    Error(exercise.UpdateTagsExerciseNotFound) -> wisp.not_found()
    Error(exercise.InvalidSelectedTags) ->
      view.exercise_tags_form(
        exercise_id,
        tags,
        selected,
        option.Some(
          "Some selected tags are no longer available. Choose your tags again.",
        ),
      )
      |> web.html_response(422)
    Error(exercise.UpdateTagsDbError(error)) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      view.exercise_tags_form(
        exercise_id,
        tags,
        selected,
        option.Some("Could not save tags. Please try again."),
      )
      |> web.html_response(500)
    }
  }
}

pub fn view_create_page(
  req: Request,
  auth_session_id: Id(AuthSession),
  ctx: Ctx,
) {
  case tag.all_for_session(ctx.db, auth_session_id) {
    Ok(tags) ->
      exercise_form.create()
      |> view.create_page(tags)
      |> web.document_response(200)
    Error(error) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      wisp.internal_server_error()
    }
  }
}

pub fn create(req: Request, auth_session_id: Id(AuthSession), ctx: Ctx) {
  use formdata <- wisp.require_form(req)

  use tags <- web.require_ok(
    tag.all_for_session(ctx.db, auth_session_id)
    |> result.map_error(fn(error) {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      wisp.internal_server_error()
    }),
  )

  let raw_form = exercise_form.create() |> form.add_values(formdata.values)

  use values <- web.require_ok(
    form.run(raw_form)
    |> result.map_error(fn(form) {
      view.create_form(form, tags) |> web.html_response(422)
    }),
  )

  case exercise.create(ctx.db, auth_session_id, values.name, values.tag_ids) {
    Ok(Nil) -> web.redirect(req, "/exercises")
    Error(exercise.CreateExerciseSessionNotFound) ->
      web.redirect(req, "/sign-in")
      |> cookies.clear(req, cookies.Auth)
    Error(exercise.ExerciseNameAlreadyExists) ->
      raw_form
      |> form.add_error(
        "name",
        form.CustomError("An exercise with this name already exists."),
      )
      |> view.create_form(tags)
      |> web.html_response(422)
    Error(exercise.InvalidExerciseTags) ->
      raw_form
      |> form.add_error(
        "name",
        form.CustomError(
          "Some selected tags are no longer available. Choose your tags again.",
        ),
      )
      |> view.create_form(tags)
      |> web.html_response(422)
    Error(exercise.CreateExerciseDbError(error)) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      raw_form
      |> form.add_error(
        "name",
        form.CustomError("Could not save your exercise. Please try again."),
      )
      |> view.create_form(tags)
      |> web.html_response(500)
    }
  }
}
