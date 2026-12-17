import argus
import gleam/bit_array
import gleam/bool
import gleam/crypto
import gleam/int
import gleam/result
import gleam/string

pub opaque type EmailVerificationCode {
  EmailVerificationCode(value: String)
}

pub fn generate() {
  let random_bytes = crypto.strong_random_bytes(4)

  let assert <<n:unsigned-big-size(32)>> = random_bytes

  let code = n % 100_000_000

  string.pad_start(int.to_string(code), 8, "0") |> EmailVerificationCode
}

pub fn verify(left: EmailVerificationCode, right: EmailVerificationCode) {
  let is_valid = {
    crypto.secure_compare(
      bit_array.from_string(left.value),
      bit_array.from_string(right.value),
    )
  }

  use <- bool.guard(when: !is_valid, return: Error(Nil))

  Ok(Nil)
}

pub fn to_string(code: EmailVerificationCode) {
  code.value
}

pub fn hash(code: EmailVerificationCode) -> String {
  let assert Ok(hashes) = argus.hasher() |> argus.hash(code.value)
  hashes.encoded_hash
}

pub fn verify_hash(
  hash: String,
  code: EmailVerificationCode,
) -> Result(Nil, Nil) {
  case argus.verify(hash, code.value) |> result.unwrap(False) {
    True -> Ok(Nil)
    False -> Error(Nil)
  }
}

pub fn from_string(code: String) {
  EmailVerificationCode(code)
}
