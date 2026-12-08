import gym_graphs/ctx.{type Ctx}
import gym_graphs/identity/sign_up
import wisp

pub fn view_start_page() {
  todo
}

pub fn start(req: wisp.Request, ctx: Ctx) {
  use form <- wisp.require_form(req)

  case sign_up.start(ctx.db, ctx.mailer, "") {
    Ok(a) -> todo
    Error(sign_up.EmailAlreadyUsed) -> todo
    Error(sign_up.DatabaseError(query_error)) -> todo
    Error(sign_up.MailError(_)) -> todo
  }
}
