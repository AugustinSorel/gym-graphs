import formal/form.{type Form}
import gym_graphs/web/auth/fields

pub type VerifyPasswordForm {
  VerifyPasswordForm(password: String)
}

pub fn verify_password() -> Form(VerifyPasswordForm) {
  form.new({
    use password <- form.field("password", fields.password())
    form.success(VerifyPasswordForm(password:))
  })
}
