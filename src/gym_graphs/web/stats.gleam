import gleam/option
import gleam/string
import gym_graphs/ctx.{type Ctx}
import gym_graphs/id.{type Id}
import gym_graphs/identity/account
import gym_graphs/identity/session.{type AuthSession}
import gym_graphs/web/cookies
import gym_graphs/web/stats/view
import gym_graphs/web/web
import gym_graphs/weight
import wisp.{type Request}

pub fn view_page(req: Request, auth_session_id: Id(AuthSession), ctx: Ctx) {
  case account.profile_for_session(ctx.db, auth_session_id) {
    Ok(option.Some(profile)) -> {
      // Mock totals stay in grams until the view formats them for the user.
      let summary =
        view.Summary(
          total_volume: weight.from_grams(76_800_000),
          total_sets: 120,
          total_weight: weight.from_grams(9_600_000),
          exercises_count: 6,
        )
      view.page(summary, profile.weight_unit) |> web.document_response(200)
    }
    Ok(option.None) ->
      web.redirect(req, "/sign-in") |> cookies.clear(req, cookies.Auth)
    Error(error) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      wisp.internal_server_error()
    }
  }
}
