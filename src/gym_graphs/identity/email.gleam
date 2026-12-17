pub opaque type Email {
  Email(value: String)
}

pub fn from_string(value: String) {
  Email(value)
}

pub fn to_string(email: Email) {
  email.value
}
