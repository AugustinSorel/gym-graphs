import gleam/bool
import gleam/float
import gleam/int
import gleam/result
import gym_graphs/identity/account.{
  type OneRepMaxAlgorithm, Adams, Baechle, Berger, Brown, Brzycki, Epley,
  Kemmler, Landers, Lombardi, Mayhew, Naclerio, Oconner, Wathen,
}

pub type CalculationError {
  InvalidWeight
  InvalidRepetitions
  FormulaUndefined
}

pub fn calculate(
  weight_in_grams: Int,
  repetitions: Int,
  algorithm: OneRepMaxAlgorithm,
) -> Result(Float, CalculationError) {
  use <- bool.guard(when: weight_in_grams <= 0, return: Error(InvalidWeight))
  use <- bool.guard(when: repetitions <= 0, return: Error(InvalidRepetitions))

  let weight = int.to_float(weight_in_grams)
  let reps = int.to_float(repetitions)

  use estimate <- result.try(case algorithm {
    Adams -> Ok(weight /. { 1.0 -. 0.02 *. reps })
    Baechle -> Ok(weight *. { 1.0 +. 0.033 *. reps })
    Berger ->
      float.power(1.0261, of: -0.0262 *. reps)
      |> result.map_error(fn(_) { FormulaUndefined })
      |> result.map(fn(factor) { weight *. factor })
    Brown -> Ok(weight *. { 0.9849 +. 0.0328 *. reps })
    Brzycki -> Ok({ weight *. 36.0 } /. { 37.0 -. reps })
    Epley -> Ok(weight *. { 1.0 +. reps /. 30.0 })
    Kemmler ->
      Ok(
        weight
        *. {
          0.988
          +. 0.0104
          *. reps
          +. 0.0019
          *. reps
          *. reps
          -. 0.0000584
          *. reps
          *. reps
          *. reps
        },
      )
    Landers -> Ok(weight /. { 1.013 -. 0.0267123 *. reps })
    Lombardi ->
      float.power(reps, of: 0.1)
      |> result.map_error(fn(_) { FormulaUndefined })
      |> result.map(fn(factor) { weight *. factor })
    Mayhew ->
      Ok(
        { 100.0 *. weight }
        /. { 52.2 +. 41.9 *. float.exponential(-0.055 *. reps) },
      )

    Naclerio -> Ok(weight /. { 0.951 *. float.exponential(-0.021 *. reps) })
    Oconner -> Ok(weight *. { 1.0 +. 0.025 *. reps })
    Wathen ->
      Ok(
        { 100.0 *. weight }
        /. { 48.8 +. 53.8 *. float.exponential(-0.075 *. reps) },
      )
  })

  case estimate >. 0.0 {
    True -> Ok(estimate)
    False -> Error(FormulaUndefined)
  }
}
