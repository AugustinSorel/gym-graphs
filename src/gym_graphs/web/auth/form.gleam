import formal/form.{type Form}
import gym_graphs/identity/email.{type Email}
import gym_graphs/web/auth/fields

pub type SignInForm {
  SignInForm(email: Email, password: String)
}

pub fn sign_in() -> Form(SignInForm) {
  form.new({
    use email <- form.field("email", fields.email())
    use password <- form.field("password", fields.password())
    form.success(SignInForm(email:, password:))
  })
}
