import gleam/result
import gleam/string
import gym_graphs/ctx.{type Ctx}
import gym_graphs/id.{type Id}
import gym_graphs/identity/session.{type AuthSession}
import gym_graphs/web/exercise/view
import gym_graphs/web/web
import gym_graphs/workout/exercise
import gym_graphs/workout/tag
import wisp.{type Request}

pub fn view_page(req: Request, auth_session_id: Id(AuthSession), ctx: Ctx) {
  let res = {
    use count <- result.try(exercise.count_for_session(ctx.db, auth_session_id))
    use tags <- result.try(tag.all_for_session(ctx.db, auth_session_id))
    Ok(#(count, tags))
  }

  case res {
    Ok(#(count, tags)) -> view.page(count, tags) |> web.document_response(200)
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
    Ok(tags) -> view.create_page(tags) |> web.document_response(200)
    Error(error) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      wisp.internal_server_error()
    }
  }
}
