import formal/form.{type Form}
import gym_graphs/identity/email.{type Email}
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
