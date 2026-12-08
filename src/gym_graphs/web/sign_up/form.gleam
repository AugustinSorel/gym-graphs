import formal/form.{type Form}
import gleam/string
import gym_graphs/identity/email_verification_code.{type EmailVerificationCode}
import gym_graphs/identity/sign_up.{type Email}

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

fn email_field() {
  form.parse_email
  |> form.map(string.trim)
  |> form.check_not_empty
  |> form.check_string_length_less_than(255)
  |> form.map(sign_up.to_email)
}

fn code_field() {
  form.parse_string
  |> form.check_not_empty
  |> form.check_string_length_more_than(7)
  |> form.check_string_length_less_than(9)
  |> form.map(email_verification_code.from_string)
}
