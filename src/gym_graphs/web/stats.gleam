import gleam/option
import gleam/result
import gleam/string
import gym_graphs/ctx.{type Ctx}
import gym_graphs/id.{type Id}
import gym_graphs/identity/account
import gym_graphs/identity/session.{type AuthSession}
import gym_graphs/web/cookies
import gym_graphs/web/stats/view
import gym_graphs/web/web
import gym_graphs/workout/stats
import wisp.{type Request}

pub fn view_page(req: Request, auth_session_id: Id(AuthSession), ctx: Ctx) {
  let res = {
    use profile <- result.try({
      account.profile_for_session(ctx.db, auth_session_id)
    })

    use summary <- result.try(stats.for_session(ctx.db, auth_session_id))

    Ok(#(profile, summary))
  }

  case res {
    Ok(#(option.Some(profile), option.Some(summary))) ->
      view.page(summary, profile.weight_unit) |> web.document_response(200)
    Ok(_) -> web.redirect(req, "/sign-in") |> cookies.clear(req, cookies.Auth)
    Error(error) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      wisp.internal_server_error()
    }
  }
}
