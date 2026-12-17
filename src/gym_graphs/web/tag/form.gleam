import formal/form.{type Form}
import gleam/string

pub fn create() -> Form(String) {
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
}
