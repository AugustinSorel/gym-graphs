import gleam/http.{Delete, Get, Patch, Post}
import gym_graphs/ctx.{type Ctx}
import gym_graphs/web/handlers/sign_up_handler
import gym_graphs/web/middleware
import wisp.{type Request}

pub fn handle_request(req: Request, ctx: Ctx) {
  use req <- middleware.global(req)

  case req.method, wisp.path_segments(req) {
    Get, ["sign-up"] -> sign_up_handler.view_start_page()
    Post, ["sign-up"] -> sign_up_handler.start(req, ctx)

    _, _ -> wisp.not_found()
  }
}
