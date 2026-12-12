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
  Profile(name: Name, email_address: Email)
}

pub type Details {
  Details(profile: Profile, tags: List(Tag))
}

pub type Tag {
  Tag(id: Id(Tag), name: String)
}

pub type AccountError {
  AuthSessionNotFound
  AccountDbError(pog.QueryError)
}

pub fn details_for_session(
  db: pog.Connection,
  session_id: Id(AuthSession),
) -> Result(Details, AccountError) {
  use profile <- result.try(
    profile_for_session(db, session_id)
    |> result.map_error(AccountDbError)
    |> result.try(option.to_result(_, AuthSessionNotFound)),
  )
  use tags <- result.try(
    tags_for_session(db, session_id) |> result.map_error(AccountDbError),
  )
  Ok(Details(profile, tags))
}

pub fn profile_for_session(db: pog.Connection, session_id: Id(AuthSession)) {
  sql.select_account_profile_by_auth_session(db, id.to_int(session_id))
  |> result.map(db.extract_row)
  |> result.map(
    option.map(_, fn(row) {
      Profile(
        name: Name(row.name),
        email_address: email.from_string(row.email_address),
      )
    }),
  )
}

fn tags_for_session(
  db: pog.Connection,
  session_id: Id(AuthSession),
) -> Result(List(Tag), pog.QueryError) {
  sql.select_account_tags_by_auth_session(db, id.to_int(session_id))
  |> result.map(fn(returned) {
    list.map(returned.rows, fn(row) { Tag(id.from_int(row.id), row.name) })
  })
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
