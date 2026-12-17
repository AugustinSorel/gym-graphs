import gleam/option
import gleam/result
import gleam/string
import gym_graphs/ctx.{type Ctx}
import gym_graphs/id.{type Id}
import gym_graphs/identity/account_deletion.{type AccountDeletionSession}
import gym_graphs/identity/session.{type AuthSession}
import gym_graphs/web/cookies
import gym_graphs/web/web
import wisp.{type Request, type Response}

pub fn require_unverified(
  req: Request,
  auth_session_id: Id(AuthSession),
  ctx: Ctx,
  next: fn(AccountDeletionSession) -> Response,
) -> Response {
  use deletion_session <- require(req, auth_session_id, ctx)

  case option.is_some(deletion_session.user_identity_verified_at) {
    True -> web.redirect(req, "/delete-account/confirm")
    False -> next(deletion_session)
  }
}

pub fn require_verified(
  req: Request,
  auth_session_id: Id(AuthSession),
  ctx: Ctx,
  next: fn(AccountDeletionSession) -> Response,
) -> Response {
  use deletion_session <- require(req, auth_session_id, ctx)

  case option.is_some(deletion_session.user_identity_verified_at) {
    True -> next(deletion_session)
    False -> web.redirect(req, "/delete-account/verify-password")
  }
}

pub fn require(
  req: Request,
  auth_session_id: Id(AuthSession),
  ctx: Ctx,
  next: fn(AccountDeletionSession) -> Response,
) -> Response {
  let token =
    cookies.get(req, cookies.AccountDeletion)
    |> result.map_error(fn(_) {
      web.redirect(req, "/account")
      |> cookies.clear(req, cookies.AccountDeletion)
    })

  use token <- web.require_ok(token)

  case account_deletion.verify_token(ctx.db, token, auth_session_id) {
    Ok(deletion_session) -> next(deletion_session)
    Error(account_deletion.MalformedToken)
    | Error(account_deletion.AccountDeletionSessionNotFound)
    | Error(account_deletion.InvalidSecret) ->
      web.redirect(req, "/account")
      |> cookies.clear(req, cookies.AccountDeletion)
    Error(account_deletion.DbError(error)) -> {
      wisp.log_error(req.path <> " " <> string.inspect(error))
      wisp.internal_server_error()
    }
  }
}
