import formal/form.{type Form}
import gleam/result
import gleam/string
import gym_graphs/identity/account.{type Name, type OneRepMaxAlgorithm}
import gym_graphs/weight.{type WeightUnit}

pub fn one_rep_max_algorithm() -> Form(OneRepMaxAlgorithm) {
  form.new({
    use algorithm <- form.field("one_rep_max_algorithm", one_rep_max_field())
    form.success(algorithm)
  })
}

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
      ["kg"] -> Ok(weight.Kg)
      ["lbs"] -> Ok(weight.Lbs)
      _ -> Error(#(weight.Kg, "Choose kg or lbs."))
    }
  })
}

fn one_rep_max_field() {
  form.parse(fn(values) {
    case values {
      [value] ->
        account.one_rep_max_algorithm_from_string(value)
        |> result.map_error(fn(message) { #(account.Epley, message) })
      _ -> Error(#(account.Epley, "Choose a supported one rep max algorithm."))
    }
  })
}
