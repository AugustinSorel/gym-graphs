import formal/form.{type Form}
import gleam/list
import gleam/string
import gym_graphs/identity/email.{type Email}
import gym_graphs/identity/email_verification_code.{type EmailVerificationCode}
import gym_graphs/web/auth/fields

pub type StartForm {
  StartForm(email: Email)
}

pub fn start() -> Form(StartForm) {
  form.new({
    use email <- form.field("email", fields.email())
    form.success(StartForm(email:))
  })
}

pub type VerifyEmailCodeForm {
  VerifyEmailCodeForm(code: EmailVerificationCode)
}

pub fn verify_email_code() -> Form(VerifyEmailCodeForm) {
  form.new({
    use code <- form.field(
      "code",
      form.parse_string
        |> form.check_not_empty
        |> form.check_string_length_more_than(7)
        |> form.check_string_length_less_than(9)
        |> form.check(fn(code) {
          case
            code
            |> string.to_graphemes
            |> list.all(fn(digit) { string.contains("0123456789", digit) })
          {
            True -> Ok(code)
            False -> Error("Enter an 8-digit verification code.")
          }
        })
        |> form.map(email_verification_code.from_string),
    )
    form.success(VerifyEmailCodeForm(code:))
  })
}

pub type SetPasswordForm {
  SetPasswordForm(password: String)
}

pub fn set_password() -> Form(SetPasswordForm) {
  form.new({
    use password <- form.field("password", fields.password())
    form.success(SetPasswordForm(password:))
  })
}
