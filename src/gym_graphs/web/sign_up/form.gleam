import formal/form.{type Form}
import gleam/string
import gym_graphs/identity/email.{type Email}
import gym_graphs/identity/email_verification_code.{type EmailVerificationCode}

pub type StartForm {
  StartForm(email: Email)
}

pub fn start() -> Form(StartForm) {
  form.new({
    use email <- form.field("email", email_field())
    form.success(StartForm(email:))
  })
}

pub type VerifyEmailForm {
  VerifyEmailForm(code: EmailVerificationCode)
}

pub fn verify_email() -> Form(VerifyEmailForm) {
  form.new({
    use code <- form.field("code", code_field())
    form.success(VerifyEmailForm(code:))
  })
}

pub type SetPasswordForm {
  SetPasswordForm(password: String)
}

pub fn set_password() -> Form(SetPasswordForm) {
  form.new({
    use password <- form.field("password", { password_field() })
    form.success(SetPasswordForm(password:))
  })
}

fn email_field() {
  form.parse_email
  |> form.map(string.trim)
  |> form.check_not_empty
  |> form.check_string_length_less_than(255)
  |> form.map(email.from_string)
}

fn code_field() {
  form.parse_string
  |> form.check_not_empty
  |> form.check_string_length_more_than(7)
  |> form.check_string_length_less_than(9)
  |> form.map(email_verification_code.from_string)
}

pub fn password_field() {
  form.parse_string
  |> form.check_not_empty
  |> form.check_string_length_more_than(7)
  |> form.check_string_length_less_than(72)
}
