import aws4_request
import gleam/http
import gleam/http/request
import gleam/httpc
import gleam/json
import gleam/result
import gym_graphs/mail

pub fn new(
  access_key_id: String,
  secret_access_key: String,
  region: String,
  from_address: String,
) -> mail.Mailer {
  let signer =
    aws4_request.signer(access_key_id, secret_access_key, region, "ses")

  fn(recipient, content) { send(signer, from_address, recipient, content) }
}

fn send(
  signer: aws4_request.Signer,
  from_address: String,
  recipient: String,
  content: mail.Content,
) -> Result(Nil, mail.SendError) {
  let body =
    json.object([
      #("FromEmailAddress", json.string(from_address)),
      #(
        "Destination",
        json.object([
          #("ToAddresses", json.array([recipient], json.string)),
        ]),
      ),
      #(
        "Content",
        json.object([
          #(
            "Simple",
            json.object([
              #("Subject", utf8_content(content.subject)),
              #(
                "Body",
                json.object([
                  #("Text", utf8_content(content.text)),
                  #("Html", utf8_content(content.html)),
                ]),
              ),
            ]),
          ),
        ]),
      ),
    ])
    |> json.to_string

  let unsigned =
    request.new()
    |> request.set_scheme(http.Https)
    |> request.set_host("email." <> signer.region <> ".amazonaws.com")
    |> request.set_method(http.Post)
    |> request.set_path("/v2/email/outbound-emails")
    |> request.set_header("content-type", "application/json")
    |> request.set_body(body)

  // The signer holds configuration; signing still uses the current time.
  let signed = aws4_request.sign_string(signer, unsigned)

  use response <- result.try(
    httpc.send_bits(signed)
    |> result.map_error(fn(_) { mail.Unavailable }),
  )

  case response.status >= 200 && response.status < 300 {
    True -> Ok(Nil)
    False -> Error(mail.Rejected)
  }
}

fn utf8_content(data: String) -> json.Json {
  json.object([#("Data", json.string(data)), #("Charset", json.string("UTF-8"))])
}
