import gym_graphs/ctx.{type Ctx}
import gym_graphs/identity/sign_up

pub fn view_start_page() {
  todo
}

pub fn start(ctx: Ctx) {
  case sign_up.start(ctx.db) {
    Ok(a) -> todo
    Error(sign_up.EmailAlreadyUsed) -> todo
    Error(sign_up.DatabaseError(query_error)) -> todo
  }
}
