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
