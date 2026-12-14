import gleam/float
import gleam/int
import gleam/list
import gleam/string
import gym_graphs/weight.{type Weight, type WeightUnit}

pub fn weight(value: Weight, unit: WeightUnit) -> String {
  weight.in_unit(value, unit) |> number()
}

pub fn number(value: Float) -> String {
  let rounded = float.round(value *. 100.0)
  let absolute = int.absolute_value(rounded)
  let whole = integer(absolute / 100)
  let fraction = absolute % 100
  let decimals = case fraction {
    0 -> ""
    _ if fraction % 10 == 0 -> "." <> int.to_string(fraction / 10)
    _ if fraction < 10 -> ".0" <> int.to_string(fraction)
    _ -> "." <> int.to_string(fraction)
  }
  let sign = case rounded < 0 {
    True -> "-"
    False -> ""
  }
  sign <> whole <> decimals
}

pub fn integer(value: Int) -> String {
  let digits =
    value
    |> int.absolute_value()
    |> int.to_string()
    |> string.to_graphemes()
    |> list.reverse()
    |> list.sized_chunk(3)
    |> list.map(fn(chunk) { chunk |> list.reverse() |> string.join("") })
    |> list.reverse()
    |> string.join(",")

  case value < 0 {
    True -> "-" <> digits
    False -> digits
  }
}
