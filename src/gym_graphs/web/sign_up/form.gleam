import formal/form
import gleam/string
import gym_graphs/identity/sign_up.{type Email}

pub type StartForm {
  StartForm(email: Email)
}

pub fn start() -> form.Form(StartForm) {
  form.new({
    use email <- form.field("email", email_field())
    form.success(StartForm(email:))
  })
}

fn email_field() {
  form.parse_email
  |> form.map(string.trim)
  |> form.check_not_empty
  |> form.check_string_length_less_than(255)
  |> form.map(sign_up.to_email)
}
