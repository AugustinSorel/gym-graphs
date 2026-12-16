import gleam/float
import gleam/int

pub opaque type Weight {
  Weight(grams: Int)
}

pub type WeightUnit {
  Kg
  Lbs
}

pub fn from_grams(grams: Int) -> Weight {
  Weight(grams)
}

pub fn from_unit(value: Float, unit: WeightUnit) -> Result(Weight, Nil) {
  let grams_per_unit = case unit {
    Kg -> 1000.0
    Lbs -> 453.59237
  }
  case value >=. 0.0 && value <=. 2_147_483_647.0 /. grams_per_unit {
    True -> Ok(Weight(float.round(value *. grams_per_unit)))
    False -> Error(Nil)
  }
}

pub fn in_grams(value: Weight) -> Int {
  value.grams
}

pub fn in_unit(value: Weight, unit: WeightUnit) -> Float {
  let grams = int.to_float(value.grams)
  case unit {
    Kg -> grams /. 1000.0
    Lbs -> grams /. 453.59237
  }
}

pub fn unit_abbreviation(unit: WeightUnit) -> String {
  case unit {
    Kg -> "kg"
    Lbs -> "lbs"
  }
}

pub fn unit_name(unit: WeightUnit) -> String {
  case unit {
    Kg -> "kilograms"
    Lbs -> "pounds"
  }
}
