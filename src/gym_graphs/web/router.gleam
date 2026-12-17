import gleam/http.{Delete, Get, Patch, Post}
import gym_graphs/ctx.{type Ctx}
import gym_graphs/web/account
import gym_graphs/web/account_deletion
import gym_graphs/web/auth
import gym_graphs/web/exercise
import gym_graphs/web/home
import gym_graphs/web/middleware
import gym_graphs/web/password_reset
import gym_graphs/web/password_update
import gym_graphs/web/sign_up
import gym_graphs/web/stats
import gym_graphs/web/tag
import gym_graphs/web/workout_set
import wisp.{type Request}

pub fn handle_request(req: Request, ctx: Ctx) -> wisp.Response {
  use req <- middleware.global(req)

  case req.method, wisp.path_segments(req) {
    Get, [] -> {
      use <- middleware.require_guest(req, ctx)
      home.view_page()
    }
    Get, ["sign-up"] -> {
      use <- middleware.require_guest(req, ctx)
      sign_up.view_start_page()
    }
    Post, ["sign-up"] -> {
      use <- middleware.require_guest(req, ctx)
      sign_up.start(req, ctx)
    }
    Get, ["sign-up", "verify-email-address"] -> {
      use <- middleware.require_guest(req, ctx)
      sign_up.view_verify_email_page(req, ctx)
    }
    Post, ["sign-up", "verify-email-address"] -> {
      use <- middleware.require_guest(req, ctx)
      sign_up.verify_email(req, ctx)
    }
    Post, ["sign-up", "verify-email-address", "resend"] -> {
      use <- middleware.require_guest(req, ctx)
      sign_up.resend(req, ctx)
    }
    Post, ["sign-up", "verify-email-address", "cancel"] -> {
      use <- middleware.require_guest(req, ctx)
      sign_up.cancel(req, ctx)
    }
    Get, ["sign-up", "set-password"] -> {
      use <- middleware.require_guest(req, ctx)
      sign_up.view_set_password_page(req, ctx)
    }
    Post, ["sign-up", "set-password"] -> {
      use <- middleware.require_guest(req, ctx)
      sign_up.set_password(req, ctx)
    }

    Get, ["sign-in"] -> {
      use <- middleware.require_guest(req, ctx)
      auth.view_sign_in_page()
    }
    Post, ["sign-in"] -> {
      use <- middleware.require_guest(req, ctx)
      auth.sign_in(req, ctx)
    }

    Get, ["reset-password"] -> {
      password_reset.view_start_page()
    }
    Post, ["reset-password"] -> {
      password_reset.start(req, ctx)
    }
    Get, ["reset-password", "verify-email-code"] -> {
      password_reset.view_verify_email_code_page(req, ctx)
    }
    Post, ["reset-password", "verify-email-code"] -> {
      password_reset.verify_email_code(req, ctx)
    }
    Post, ["reset-password", "verify-email-code", "cancel"] -> {
      password_reset.cancel(req, ctx)
    }
    Get, ["reset-password", "set-new-password"] -> {
      password_reset.view_set_password_page(req, ctx)
    }
    Post, ["reset-password", "set-new-password"] -> {
      password_reset.set_password(req, ctx)
    }

    Get, ["exercises"] -> {
      use auth_session <- middleware.require_auth(req, ctx)
      exercise.view_page(req, auth_session.id, ctx)
    }
    Get, ["exercises", "new"] -> {
      use auth_session <- middleware.require_auth(req, ctx)
      exercise.view_create_page(req, auth_session.id, ctx)
    }
    Get, ["exercises", "rows"] -> {
      use auth_session <- middleware.require_auth(req, ctx)
      exercise.rows_page(req, auth_session.id, ctx)
    }
    Get, ["exercises", exercise_id] -> {
      use auth_session <- middleware.require_auth(req, ctx)
      exercise.view_detail_page(req, auth_session.id, exercise_id, ctx)
    }
    Get, ["exercises", exercise_id, "sets"] -> {
      use auth_session <- middleware.require_auth(req, ctx)
      exercise.sets_page(req, auth_session.id, exercise_id, ctx)
    }
    Get, ["exercises", exercise_id, "sets", "new"] -> {
      use auth_session <- middleware.require_auth(req, ctx)
      workout_set.view_new_page(req, auth_session.id, exercise_id, ctx)
    }
    Get, ["exercises", exercise_id, "sets", "row"] -> {
      use auth_session <- middleware.require_auth(req, ctx)
      workout_set.view_new_row(req, auth_session.id, exercise_id, ctx)
    }
    Post, ["exercises", exercise_id, "sets"] -> {
      use auth_session <- middleware.require_auth(req, ctx)
      workout_set.create(req, auth_session.id, exercise_id, ctx)
    }
    Get, ["exercises", exercise_id, "sets", set_id, "edit"] -> {
      use auth_session <- middleware.require_auth(req, ctx)
      workout_set.view_edit_page(req, auth_session.id, exercise_id, set_id, ctx)
    }
    Get, ["exercises", exercise_id, "sets", set_id, "confirm-delete"] -> {
      use auth_session <- middleware.require_auth(req, ctx)
      workout_set.view_confirm_delete_page(
        req,
        auth_session.id,
        exercise_id,
        set_id,
        ctx,
      )
    }
    Delete, ["exercises", exercise_id, "sets", set_id] -> {
      use auth_session <- middleware.require_auth(req, ctx)
      workout_set.delete(req, auth_session.id, exercise_id, set_id, ctx)
    }
    Patch, ["exercises", exercise_id, "sets", set_id] -> {
      use auth_session <- middleware.require_auth(req, ctx)
      workout_set.update(req, auth_session.id, exercise_id, set_id, ctx)
    }
    Get, ["exercises", exercise_id, "name"] -> {
      use auth_session <- middleware.require_auth(req, ctx)
      exercise.view_edit_name_page(req, auth_session.id, exercise_id, ctx)
    }
    Get, ["exercises", exercise_id, "confirm-delete"] -> {
      use auth_session <- middleware.require_auth(req, ctx)
      exercise.view_confirm_delete_page(req, auth_session.id, exercise_id, ctx)
    }
    Delete, ["exercises", exercise_id] -> {
      use auth_session <- middleware.require_auth(req, ctx)
      exercise.delete(req, auth_session.id, exercise_id, ctx)
    }
    Patch, ["exercises", exercise_id, "name"] -> {
      use auth_session <- middleware.require_auth(req, ctx)
      exercise.rename(req, auth_session.id, exercise_id, ctx)
    }
    Post, ["exercises"] -> {
      use auth_session <- middleware.require_auth(req, ctx)
      exercise.create(req, auth_session.id, ctx)
    }
    Patch, ["exercises", exercise_id, "tags"] -> {
      use auth_session <- middleware.require_auth(req, ctx)
      exercise.update_tags(req, auth_session.id, exercise_id, ctx)
    }

    Get, ["stats"] -> {
      use auth_session <- middleware.require_auth(req, ctx)
      stats.view_page(req, auth_session.id, ctx)
    }

    Get, ["account"] -> {
      use auth_session <- middleware.require_auth(req, ctx)
      account.view_page(req, auth_session.id, ctx)
    }
    Get, ["account", "tags"] -> {
      use auth_session <- middleware.require_auth(req, ctx)
      account.tags_page(req, auth_session.id, ctx)
    }
    Patch, ["account", "weight-unit"] -> {
      use auth_session <- middleware.require_auth(req, ctx)
      account.update_weight_unit(req, auth_session.id, ctx)
    }
    Patch, ["account", "one-rep-max-algorithm"] -> {
      use auth_session <- middleware.require_auth(req, ctx)
      account.update_one_rep_max_algorithm(req, auth_session.id, ctx)
    }
    Get, ["account", "name"] -> {
      use auth_session <- middleware.require_auth(req, ctx)
      account.view_edit_name_page(req, auth_session.id, ctx)
    }
    Patch, ["account", "name"] | Post, ["account", "name"] -> {
      use auth_session <- middleware.require_auth(req, ctx)
      account.update_name(req, auth_session.id, ctx)
    }

    Get, ["tags", "new"] -> {
      use _auth_session <- middleware.require_auth(req, ctx)
      tag.view_create_page()
    }
    Post, ["tags", "new"] -> {
      use auth_session <- middleware.require_auth(req, ctx)
      tag.create(req, auth_session.id, ctx)
    }
    Get, ["tags", tag_id, "name"] -> {
      use auth_session <- middleware.require_auth(req, ctx)
      tag.view_edit_name_page(req, auth_session.id, tag_id, ctx)
    }
    Patch, ["tags", tag_id, "name"] -> {
      use auth_session <- middleware.require_auth(req, ctx)
      tag.rename(req, auth_session.id, tag_id, ctx)
    }
    Get, ["tags", tag_id, "confirm-delete"] -> {
      use auth_session <- middleware.require_auth(req, ctx)
      tag.view_confirm_delete_page(req, auth_session.id, tag_id, ctx)
    }
    Delete, ["tags", tag_id] -> {
      use auth_session <- middleware.require_auth(req, ctx)
      tag.delete(req, auth_session.id, tag_id, ctx)
    }

    Post, ["update-password"] -> {
      use auth_session <- middleware.require_auth(req, ctx)
      password_update.start(req, auth_session.id, ctx)
    }
    Get, ["update-password", "verify-password"] -> {
      use auth_session <- middleware.require_auth(req, ctx)
      password_update.view_verify_password_page(req, auth_session.id, ctx)
    }
    Post, ["update-password", "verify-password"] -> {
      use auth_session <- middleware.require_auth(req, ctx)
      password_update.verify_password(req, auth_session.id, ctx)
    }
    Get, ["update-password", "set-new-password"] -> {
      use auth_session <- middleware.require_auth(req, ctx)
      password_update.view_set_password_page(req, auth_session.id, ctx)
    }
    Post, ["update-password", "set-new-password"] -> {
      use auth_session <- middleware.require_auth(req, ctx)
      password_update.set_password(req, auth_session.id, ctx)
    }
    Post, ["update-password", "cancel"] -> {
      use auth_session <- middleware.require_auth(req, ctx)
      password_update.cancel(req, auth_session.id, ctx)
    }

    Post, ["delete-account"] -> {
      use auth_session <- middleware.require_auth(req, ctx)
      account_deletion.start(req, auth_session.id, ctx)
    }
    Get, ["delete-account", "verify-password"] -> {
      use auth_session <- middleware.require_auth(req, ctx)
      account_deletion.view_verify_password_page(req, auth_session.id, ctx)
    }
    Post, ["delete-account", "verify-password"] -> {
      use auth_session <- middleware.require_auth(req, ctx)
      account_deletion.verify_password(req, auth_session.id, ctx)
    }
    Get, ["delete-account", "confirm"] -> {
      use auth_session <- middleware.require_auth(req, ctx)
      account_deletion.view_confirm_page(req, auth_session.id, ctx)
    }
    Post, ["delete-account", "confirm"] -> {
      use auth_session <- middleware.require_auth(req, ctx)
      account_deletion.confirm(req, auth_session.id, ctx)
    }
    Post, ["delete-account", "cancel"] -> {
      use auth_session <- middleware.require_auth(req, ctx)
      account_deletion.cancel(req, auth_session.id, ctx)
    }

    Post, ["sign-out"] -> {
      use auth_session <- middleware.require_auth(req, ctx)
      auth.sign_out(req, auth_session.id, ctx)
    }

    _, _ -> wisp.not_found()
  }
}
