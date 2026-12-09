import gleam/float
import gleam/time/duration
import gym_graphs/identity/auth
import gym_graphs/identity/sign_up

// import wisp.{type Request, type Response}

pub type Cookie {
  Cookie(name: String, max_age: Int)
}

pub fn auth_session() {
  Cookie(name: "auth_session_token", max_age: auth.idle_timeout_seconds)
}

pub fn sign_up_session() {
  Cookie(name: "sign_up_session_token", max_age: sign_up.lifetime_seconds)
}

pub fn password_reset() {
  Cookie(
    name: "password_reset_session_token",
    max_age: duration.hours(1) |> duration.to_seconds() |> float.round(),
  )
}

pub fn password_update() {
  Cookie(
    name: "password_update_session_token",
    max_age: duration.hours(1) |> duration.to_seconds() |> float.round(),
  )
}

pub fn account_deletion() {
  Cookie(
    name: "account_deletion_session_token",
    max_age: duration.hours(1) |> duration.to_seconds() |> float.round(),
  )
}
// pub type Idk {
//   SignUpSession
//   AuthSession
// }

// pub fn well(idk: Idk) {
//   case idk {
//     SignUpSession -> "sign_up_session_token"
//     AuthSession -> "auth_session_token"
//   }
// }

// pub fn great(idk: Idk) {
//   case idk {
//     SignUpSession ->
//       duration.hours(24) |> duration.to_seconds() |> float.round()
//     AuthSession ->
//       duration.hours(24 * 7) |> duration.to_seconds() |> float.round()
//   }
// }

// pub fn clear(res: Response, req: Request, idk: Idk) {
//   wisp.set_cookie(
//     res,
//     req,
//     name: well(idk),
//     value: "",
//     security: wisp.Signed,
//     max_age: 0,
//   )
// }

// pub fn set(res: Response, req: Request, idk: Idk, value: String) {
//   wisp.set_cookie(
//     res,
//     req,
//     name: well(idk),
//     value:,
//     security: wisp.Signed,
//     max_age: great(idk),
//   )
// }
