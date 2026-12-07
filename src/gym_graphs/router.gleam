import gleam/http.{Delete, Get, Patch, Post}
import gym_graphs/ctx.{type Ctx}
import wisp.{type Request}

pub fn handle_request(req: Request, ctx: Ctx) {
  // use req <- web.middleware(req)

  case req.method, wisp.path_segments(req) {
    _, _ -> wisp.not_found()
  }
}
