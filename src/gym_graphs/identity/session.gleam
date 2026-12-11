import gleam/bit_array
import gleam/crypto
import gleam/int
import gleam/result
import gleam/string
import gym_graphs/id.{type Id}

pub const sign_up_lifetime_seconds = 86_400

pub const auth_lifetime_seconds = 604_800

pub const password_reset_lifetime_seconds = 3600

pub const password_update_lifetime_seconds = 3600

pub const account_deletion_lifetime_seconds = 3600

pub type AuthSession {
  AuthSession(id: Id(AuthSession), secret_hash: SessionSecretHash)
}

pub opaque type SessionSecret {
  SessionSecret(value: BitArray)
}

pub fn generate_secret() {
  crypto.strong_random_bytes(32) |> SessionSecret
}

pub opaque type SessionSecretHash {
  SessionSecretHash(value: BitArray)
}

pub fn hash_secret(secret: SessionSecret) {
  crypto.hash(crypto.Sha256, secret.value) |> SessionSecretHash
}

pub fn secret_hash_to_bit_array(secret_hash: SessionSecretHash) {
  secret_hash.value
}

pub fn bit_array_to_secret_hash(secret_hash: BitArray) {
  SessionSecretHash(secret_hash)
}

pub opaque type EncodedToken {
  EncodedToken(value: String)
}

pub fn encoded_token_to_string(token: EncodedToken) {
  token.value
}

pub fn encode_token(id: Id(a), secret: SessionSecret) {
  let encoded_secret = bit_array.base64_encode(secret.value, False)
  { int.to_string(id.to_int(id)) <> "." <> encoded_secret } |> EncodedToken
}

pub fn decode_token(raw: String) -> Result(#(Id(a), SessionSecret), Nil) {
  use #(raw_id, raw_secret) <- result.try({
    case string.split(raw, on: ".") {
      [raw_id, raw_secret] -> Ok(#(raw_id, raw_secret))
      _ -> Error(Nil)
    }
  })

  use id <- result.try(int.parse(raw_id))

  use secret <- result.map(bit_array.base64_decode(raw_secret))

  #(id.from_int(id), SessionSecret(secret))
}

pub fn verify(secret_hash: SessionSecretHash, secret: SessionSecret) {
  let candidate_hash = hash_secret(secret).value

  let is_secret_valid = crypto.secure_compare(candidate_hash, secret_hash.value)

  case is_secret_valid {
    True -> Ok(Nil)
    False -> Error(Nil)
  }
}
