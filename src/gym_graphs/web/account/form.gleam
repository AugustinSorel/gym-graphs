import formal/form.{type Form}
import gleam/string
import gym_graphs/identity/account.{type Name}

pub fn edit_name() -> Form(Name) {
  form.new({
    use name <- form.field("name", name_field())
    form.success(name)
  })
}

fn name_field() {
  form.parse_string
  |> form.map(string.trim)
  |> form.check_not_empty
  |> form.check_string_length_less_than(100)
  |> form.map(account.name_from_string)
}
