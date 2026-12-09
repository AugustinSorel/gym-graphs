import gleam/option
import pog

pub fn extract_row(idk: pog.Returned(a)) -> option.Option(a) {
  case idk {
    pog.Returned(_, rows: [entity]) -> option.Some(entity)
    pog.Returned(_, rows: _) -> option.None
  }
}

//FIX: is this any good ?
pub fn assert_row(idk: pog.Returned(a)) -> a {
  let assert pog.Returned(_, rows: [entity]) = idk

  entity
}
