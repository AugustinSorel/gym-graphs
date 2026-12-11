pub type Content {
  Content(subject: String, text: String, html: String)
}

pub type SendError {
  Unavailable
  Rejected
}

pub type Mailer =
  fn(String, Content) -> Result(Nil, SendError)
