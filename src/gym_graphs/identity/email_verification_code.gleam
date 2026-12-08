import gleam/crypto
import gleam/int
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

pub fn to_string(code: EmailVerificationCode) {
  code.value
}

pub fn from_string(code: String) {
  EmailVerificationCode(code)
}
