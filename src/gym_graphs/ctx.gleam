import pog.{type Connection}

pub type Ctx {
  Ctx(db: Connection)
}

pub fn new(db: Connection) {
  Ctx(db:)
}
