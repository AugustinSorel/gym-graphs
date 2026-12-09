import argus
import gleam/list
import gleam/result
import gleam/string
import gym_graphs/identity/email.{type Email}

pub opaque type Name {
  Name(value: String)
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
