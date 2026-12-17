import gleam/float
import gleam/int
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/result
import gleam/string
import gleam/time/duration
import gleam/time/timestamp.{type Timestamp}
import gym_graphs/weight.{type WeightUnit}
import gym_graphs/workout/workout_set.{type Input, Input}

pub type Row {
  Row(
    weight: String,
    repetitions: String,
    weight_error: Option(String),
    repetitions_error: Option(String),
  )
}

pub type SetsForm {
  SetsForm(rows: List(Row), error: Option(String))
}

pub fn row(weight: String, repetitions: String) -> Row {
  Row(weight, repetitions, None, None)
}

pub type EditForm {
  EditForm(
    row: Row,
    done_at: String,
    done_at_error: Option(String),
    error: Option(String),
  )
}

pub fn edit_prefilled(set: workout_set.Set, unit: WeightUnit) -> EditForm {
  EditForm(
    row(
      float.to_string(weight.in_unit(set.weight, unit)),
      int.to_string(set.repetitions),
    ),
    set.done_at
      |> timestamp.to_rfc3339(duration.seconds(0))
      |> string.drop_end(1)
      |> string.slice(0, 23),
    None,
    None,
  )
}

pub fn validate_edit(
  values: List(#(String, String)),
  unit: WeightUnit,
) -> Result(#(Input, Timestamp, EditForm), EditForm) {
  let checked = validate_with_limit(values, unit, edit_weight_limit(unit))
  let submitted = case checked {
    Ok(#(_, form)) -> form
    Error(form) -> form
  }
  let submitted_row = list.first(submitted.rows) |> result.unwrap(row("", ""))
  let done_at = list.key_find(values, "done_at") |> result.unwrap("")
  let parsed_date = case list.key_filter(values, "done_at") {
    [value] -> parse_done_at(value)
    _ -> Error(Nil)
  }
  let single_row =
    list.length(list.key_filter(values, "weight")) == 1
    && list.length(list.key_filter(values, "repetitions")) == 1
  let form =
    EditForm(
      submitted_row,
      done_at,
      case parsed_date {
        Ok(_) -> None
        Error(_) -> Some("Enter a valid date and time in UTC.")
      },
      case single_row {
        True -> submitted.error
        False -> Some("Submit exactly one complete set.")
      },
    )
  case checked, parsed_date, single_row {
    Ok(#([input], _)), Ok(date), True -> Ok(#(input, date, form))
    _, _, _ -> Error(form)
  }
}

fn parse_done_at(value: String) -> Result(Timestamp, Nil) {
  // datetime-local has no offset: interpret it explicitly as UTC.
  let normalized = case string.split(value, ":") {
    [_, _] -> value <> ":00"
    _ -> value
  }
  use parsed <- result.try(timestamp.parse_rfc3339(normalized <> "Z"))
  let canonical = timestamp.to_rfc3339(parsed, duration.seconds(0))
  case
    string.length(normalized) >= 19
    && string.slice(normalized, 0, 19) == string.slice(canonical, 0, 19)
    && string.slice(normalized, 0, 4) != "0000"
  {
    True -> Ok(parsed)
    False -> Error(Nil)
  }
}

pub fn validate(
  values: List(#(String, String)),
  unit: WeightUnit,
) -> Result(#(List(Input), SetsForm), SetsForm) {
  validate_with_limit(values, unit, 1000.0)
}

pub fn edit_weight_limit(unit: WeightUnit) -> Float {
  weight.in_unit(weight.from_grams(1_000_000), unit)
}

fn validate_with_limit(
  values: List(#(String, String)),
  unit: WeightUnit,
  max_weight: Float,
) -> Result(#(List(Input), SetsForm), SetsForm) {
  let weights = list.key_filter(values, "weight")
  let repetitions = list.key_filter(values, "repetitions")
  let rows = submitted_rows(weights, repetitions)
  case
    list.length(rows) >= 1
    && list.length(rows) <= 20
    && list.length(weights) == list.length(repetitions)
  {
    False -> Error(SetsForm(rows, Some("Add between 1 and 20 complete sets.")))
    True -> {
      let checked =
        list.map(rows, fn(row) {
          let parsed_weight = {
            use value <- result.try(
              float.parse(row.weight)
              |> result.or(float.parse(row.weight <> ".0")),
            )
            case value >. 0.0 && value <=. max_weight {
              False -> Error(Nil)
              True -> {
                use value <- result.try(weight.from_unit(value, unit))
                case weight.in_grams(value) > 0 {
                  True -> Ok(value)
                  False -> Error(Nil)
                }
              }
            }
          }
          let parsed_repetitions = {
            use value <- result.try(int.parse(row.repetitions))
            case value >= 1 && value <= 999 {
              True -> Ok(value)
              False -> Error(Nil)
            }
          }
          let checked_row =
            Row(
              ..row,
              weight_error: case parsed_weight {
                Ok(_) -> None
                Error(_) ->
                  Some(
                    "Enter a weight above zero and at most "
                    <> float.to_string(max_weight)
                    <> " that rounds to at least one gram.",
                  )
              },
              repetitions_error: case parsed_repetitions {
                Ok(_) -> None
                Error(_) -> Some("Enter a whole number from 1 to 999.")
              },
            )
          let input = {
            use weight <- result.try(parsed_weight)
            use repetitions <- result.try(parsed_repetitions)
            Ok(Input(repetitions, weight))
          }
          #(checked_row, input)
        })
      let form = SetsForm(list.map(checked, fn(pair) { pair.0 }), None)
      case list.try_map(checked, fn(pair) { pair.1 }) {
        Ok(inputs) -> Ok(#(inputs, form))
        Error(_) -> Error(form)
      }
    }
  }
}

fn submitted_rows(
  weights: List(String),
  repetitions: List(String),
) -> List(Row) {
  case weights, repetitions {
    [], [] -> []
    [weight, ..rest], [] -> [row(weight, ""), ..submitted_rows(rest, [])]
    [], [reps, ..rest] -> [row("", reps), ..submitted_rows([], rest)]
    [weight, ..weights], [reps, ..repetitions] -> [
      row(weight, reps),
      ..submitted_rows(weights, repetitions)
    ]
  }
}
