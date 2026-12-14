import formal/form
import gleam/result
import gleam/string
import gym_graphs/ctx.{type Ctx}
import gym_graphs/id.{type Id}
import gym_graphs/identity/session.{type AuthSession}
import gym_graphs/web/cookies
import gym_graphs/web/exercise/form as exercise_form
import gym_graphs/web/exercise/view
import gym_graphs/web/web
import gym_graphs/workout/exercise
import gym_graphs/workout/tag
import wisp.{type Request}

pub fn view_page(req: Request, auth_session_id: Id(AuthSession), ctx: Ctx) {
  let res = {
    use count <- result.try(exercise.count_for_session(ctx.db, auth_session_id))
    use tags <- result.try(tag.all_for_session(ctx.db, auth_session_id))
    use exercises <- result.try({
      exercise.all_for_session(ctx.db, auth_session_id)
    })

    Ok(#(count, tags, exercises))
  }

  case res {
    Ok(#(count, tags, exercises)) ->
      view.page(count, tags, exercises) |> web.document_response(200)
    Error(error) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      wisp.internal_server_error()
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
