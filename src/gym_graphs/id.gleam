pub opaque type Id(phantom) {
  Id(Int)
}

pub fn from_int(raw: Int) -> Id(a) {
  Id(raw)
}

pub fn to_int(id: Id(a)) -> Int {
  let Id(raw) = id
  raw
}
