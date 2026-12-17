import gleam/float
import gleam/int
import gleam/list
import gleam/string
import gleam/time/duration
import gleam/time/timestamp.{type Timestamp}
import gym_graphs/weight.{type Weight, type WeightUnit}

pub fn time_ago(done_at: Timestamp, now: Timestamp) -> String {
  let seconds =
    timestamp.difference(done_at, now)
    |> duration.to_seconds()
    |> float.round()
    |> int.max(0)
  case seconds {
    seconds if seconds < 60 -> "just now"
    seconds if seconds < 3600 ->
      case seconds / 60 {
        1 -> "1 minute ago"
        minutes -> int.to_string(minutes) <> " minutes ago"
      }
    seconds if seconds < 86_400 ->
      case seconds / 3600 {
        1 -> "1 hour ago"
        hours -> int.to_string(hours) <> " hours ago"
      }
    seconds if seconds < 2_592_000 ->
      case seconds / 86_400 {
        1 -> "yesterday"
        days -> int.to_string(days) <> " days ago"
      }
    seconds if seconds < 31_536_000 ->
      case seconds / 2_592_000 {
        1 -> "1 month ago"
        months -> int.to_string(months) <> " months ago"
      }
    seconds ->
      case seconds / 31_536_000 {
        1 -> "1 year ago"
        years -> int.to_string(years) <> " years ago"
      }
  }
}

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
