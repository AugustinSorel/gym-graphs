import gleam/float
import gleam/int
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/result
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

pub fn validate(
  values: List(#(String, String)),
  unit: WeightUnit,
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
            case value >. 0.0 && value <=. 1000.0 {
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
                    "Enter a weight above zero and at most 1000 that rounds to at least one gram.",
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
