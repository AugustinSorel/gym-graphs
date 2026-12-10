import gleam/option
import gleam/string
import gym_graphs/ctx.{type Ctx}
import gym_graphs/id.{type Id}
import gym_graphs/identity/account
import gym_graphs/identity/auth.{type AuthSession}
import gym_graphs/web/account/view
import gym_graphs/web/cookies
import gym_graphs/web/web
import wisp.{type Request}

pub fn view_page(req: Request, auth_session_id: Id(AuthSession), ctx: Ctx) {
  case account.profile_for_session(ctx.db, id.to_int(auth_session_id)) {
    Ok(option.Some(profile)) ->
      profile |> view.page() |> web.document_response(200)
    Ok(option.None) ->
      web.redirect(req, "/sign-in") |> cookies.clear(req, cookies.Auth)
    Error(error) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      wisp.internal_server_error()
    }
  }
}
