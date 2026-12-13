import formal/form.{type Form}
import gleam/string
import gym_graphs/identity/account.{type Name, type WeightUnit}

pub fn weight_unit() -> Form(WeightUnit) {
  form.new({
    use unit <- form.field("weight_unit", weight_unit_field())
    form.success(unit)
  })
}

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

fn weight_unit_field() {
  form.parse(fn(values) {
    case values {
      ["kg"] -> Ok(account.Kg)
      ["lbs"] -> Ok(account.Lbs)
      _ -> Error(#(account.Kg, "Choose kg or lbs."))
    }
  })
}
