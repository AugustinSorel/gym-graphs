import argus
import gleam/list
import gleam/option
import gleam/result
import gleam/string
import gym_graphs/db
import gym_graphs/id.{type Id}
import gym_graphs/identity/email.{type Email}
import gym_graphs/identity/session.{type AuthSession}
import gym_graphs/identity/sql
import pog

pub type Profile {
  Profile(
    name: Name,
    email_address: Email,
    weight_unit: WeightUnit,
    one_rep_max_algorithm: OneRepMaxAlgorithm,
  )
}

pub type OneRepMaxAlgorithm {
  Adams
  Baechle
  Berger
  Brown
  Brzycki
  Epley
  Kemmler
  Landers
  Lombardi
  Mayhew
  Naclerio
  Oconner
  Wathen
}

pub const one_rep_max_algorithms = [
  Adams,
  Baechle,
  Berger,
  Brown,
  Brzycki,
  Epley,
  Kemmler,
  Landers,
  Lombardi,
  Mayhew,
  Naclerio,
  Oconner,
  Wathen,
]

pub fn one_rep_max_algorithm_from_string(
  value: String,
) -> Result(OneRepMaxAlgorithm, String) {
  case value {
    "adams" -> Ok(Adams)
    "baechle" -> Ok(Baechle)
    "berger" -> Ok(Berger)
    "brown" -> Ok(Brown)
    "brzycki" -> Ok(Brzycki)
    "epley" -> Ok(Epley)
    "kemmler" -> Ok(Kemmler)
    "landers" -> Ok(Landers)
    "lombardi" -> Ok(Lombardi)
    "mayhew" -> Ok(Mayhew)
    "naclerio" -> Ok(Naclerio)
    "oconner" -> Ok(Oconner)
    "wathen" -> Ok(Wathen)
    _ -> Error("Choose a supported one rep max algorithm.")
  }
}

pub fn one_rep_max_algorithm_to_string(
  algorithm: OneRepMaxAlgorithm,
) -> String {
  case algorithm {
    Adams -> "adams"
    Baechle -> "baechle"
    Berger -> "berger"
    Brown -> "brown"
    Brzycki -> "brzycki"
    Epley -> "epley"
    Kemmler -> "kemmler"
    Landers -> "landers"
    Lombardi -> "lombardi"
    Mayhew -> "mayhew"
    Naclerio -> "naclerio"
    Oconner -> "oconner"
    Wathen -> "wathen"
  }
}

pub type WeightUnit {
  Kg
  Lbs
}

pub fn weight_unit_to_string(unit: WeightUnit) -> String {
  case unit {
    Kg -> "kg"
    Lbs -> "lbs"
  }
}

pub type AccountError {
  AuthSessionNotFound
  AccountDbError(pog.QueryError)
}

pub fn profile_for_session(db: pog.Connection, session_id: Id(AuthSession)) {
  sql.select_account_profile_by_auth_session(db, id.to_int(session_id))
  |> result.map(db.extract_row)
  |> result.map(
    option.map(_, fn(row) {
      Profile(
        name: Name(row.name),
        email_address: email.from_string(row.email_address),
        weight_unit: case row.weight_unit {
          sql.Kg -> Kg
          sql.Lbs -> Lbs
        },
        one_rep_max_algorithm: case row.one_rep_max_algorithm {
          sql.Adams -> Adams
          sql.Baechle -> Baechle
          sql.Berger -> Berger
          sql.Brown -> Brown
          sql.Brzycki -> Brzycki
          sql.Epley -> Epley
          sql.Kemmler -> Kemmler
          sql.Landers -> Landers
          sql.Lombardi -> Lombardi
          sql.Mayhew -> Mayhew
          sql.Naclerio -> Naclerio
          sql.Oconner -> Oconner
          sql.Wathen -> Wathen
        },
      )
    }),
  )
}

pub fn update_name(
  db: pog.Connection,
  session_id: Id(AuthSession),
  name: Name,
) -> Result(Nil, AccountError) {
  sql.update_account_name_by_auth_session(
    db,
    id.to_int(session_id),
    name_to_string(name),
  )
  |> result.map_error(AccountDbError)
  |> result.map(db.extract_row)
  |> result.try(option.to_result(_, AuthSessionNotFound))
  |> result.replace(Nil)
}

pub fn update_weight_unit(
  db: pog.Connection,
  session_id: Id(AuthSession),
  unit: WeightUnit,
) -> Result(Nil, AccountError) {
  let sql_unit = case unit {
    Kg -> sql.Kg
    Lbs -> sql.Lbs
  }
  sql.update_account_weight_unit_by_auth_session(
    db,
    id.to_int(session_id),
    sql_unit,
  )
  |> result.map_error(AccountDbError)
  |> result.map(db.extract_row)
  |> result.try(option.to_result(_, AuthSessionNotFound))
  |> result.replace(Nil)
}

pub fn update_one_rep_max_algorithm(
  db: pog.Connection,
  session_id: Id(AuthSession),
  algorithm: OneRepMaxAlgorithm,
) -> Result(Nil, AccountError) {
  let sql_algorithm = case algorithm {
    Adams -> sql.Adams
    Baechle -> sql.Baechle
    Berger -> sql.Berger
    Brown -> sql.Brown
    Brzycki -> sql.Brzycki
    Epley -> sql.Epley
    Kemmler -> sql.Kemmler
    Landers -> sql.Landers
    Lombardi -> sql.Lombardi
    Mayhew -> sql.Mayhew
    Naclerio -> sql.Naclerio
    Oconner -> sql.Oconner
    Wathen -> sql.Wathen
  }
  sql.update_account_one_rep_max_algorithm_by_auth_session(
    db,
    id.to_int(session_id),
    sql_algorithm,
  )
  |> result.map_error(AccountDbError)
  |> result.map(db.extract_row)
  |> result.try(option.to_result(_, AuthSessionNotFound))
  |> result.replace(Nil)
}

pub opaque type Name {
  Name(value: String)
}

pub fn name_from_string(value: String) {
  Name(value)
}

pub fn name_to_string(name: Name) {
  name.value
}

pub fn generate_name(email: Email) {
  email
  |> email.to_string
  |> string.split(on: "@")
  |> list.first()
  |> result.unwrap("unknown")
  |> Name
}

pub opaque type PasswordHash {
  PasswordHash(value: String)
}

pub fn hash_password(password: String) {
  let assert Ok(hashes) = argus.hasher() |> argus.hash(password)

  PasswordHash(hashes.encoded_hash)
}

pub fn password_hash_to_string(hash: PasswordHash) {
  hash.value
}

pub fn verify_password(left: PasswordHash, right: String) {
  left.value |> argus.verify(right) |> result.unwrap(False)
}

pub type User {
  User(id: id.Id(User), name: Name, password_hash: PasswordHash)
}

pub fn map_user(id: Int, name: String, password_hash: String) {
  User(
    id: id.from_int(id),
    name: Name(name),
    password_hash: PasswordHash(password_hash),
  )
}
