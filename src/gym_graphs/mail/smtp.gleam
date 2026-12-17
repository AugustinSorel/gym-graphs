import gleam/bit_array
import gleam/int
import gleam/list
import gleam/result
import gleam/string
import gym_graphs/mail
import mug

const timeout = 10_000

/// A plaintext SMTP adapter for a local development mail server.
/// Success means SMTP acceptance, not delivery to the recipient.
pub fn new(host: String, port: Int, from_address: String) -> mail.Mailer {
  fn(to_address, content) {
    send(host, port, from_address, to_address, content)
  }
}

fn send(
  host: String,
  port: Int,
  from_address: String,
  to_address: String,
  content: mail.Content,
) -> Result(Nil, mail.SendError) {
  use _ <- result.try(validate_header(from_address))
  use _ <- result.try(validate_header(to_address))
  use _ <- result.try(validate_header(content.subject))

  use socket <- result.try(
    mug.new(host, port: port)
    |> mug.timeout(timeout)
    |> mug.connect
    |> result.map_error(fn(_) { mail.Unavailable }),
  )

  let outcome = deliver(socket, from_address, to_address, content)
  let _ = mug.shutdown(socket)
  outcome
}

fn deliver(
  socket: mug.Socket,
  from_address: String,
  to_address: String,
  content: mail.Content,
) -> Result(Nil, mail.SendError) {
  use _ <- result.try(expect_response(socket, [220]))
  use _ <- result.try(command(socket, "EHLO localhost", [250]))
  use _ <- result.try(
    command(socket, "MAIL FROM:<" <> from_address <> ">", [250]),
  )
  use _ <- result.try(
    command(socket, "RCPT TO:<" <> to_address <> ">", [250, 251]),
  )
  use _ <- result.try(command(socket, "DATA", [354]))
  use _ <- result.try(send_bytes(
    socket,
    build_message(from_address, to_address, content) <> "\r\n.\r\n",
  ))
  use _ <- result.try(expect_response(socket, [250]))
  // The message is accepted; QUIT failure must not turn it into a send failure.
  let _ = command(socket, "QUIT", [221])
  Ok(Nil)
}

fn command(
  socket: mug.Socket,
  value: String,
  expected_codes: List(Int),
) -> Result(Nil, mail.SendError) {
  use _ <- result.try(send_bytes(socket, value <> "\r\n"))
  expect_response(socket, expected_codes)
}

fn send_bytes(
  socket: mug.Socket,
  value: String,
) -> Result(Nil, mail.SendError) {
  mug.send(socket, bit_array.from_string(value))
  |> result.map_error(fn(_) { mail.Unavailable })
}

fn expect_response(
  socket: mug.Socket,
  expected_codes: List(Int),
) -> Result(Nil, mail.SendError) {
  use response <- result.try(receive_response(socket, ""))
  use code <- result.try(
    response
    |> string.slice(at_index: 0, length: 3)
    |> int.parse
    |> result.map_error(fn(_) { mail.Rejected }),
  )

  case list.contains(expected_codes, code) {
    True -> Ok(Nil)
    False -> Error(mail.Rejected)
  }
}

fn receive_response(
  socket: mug.Socket,
  buffer: String,
) -> Result(String, mail.SendError) {
  use chunk <- result.try(
    mug.receive(socket, timeout_milliseconds: timeout)
    |> result.map_error(fn(_) { mail.Unavailable }),
  )
  use chunk <- result.try(
    bit_array.to_string(chunk)
    |> result.map_error(fn(_) { mail.Rejected }),
  )

  let response = buffer <> chunk
  case response_complete(response) {
    True -> Ok(response)
    False -> receive_response(socket, response)
  }
}

fn response_complete(response: String) -> Bool {
  string.ends_with(response, "\r\n")
  && list.any(string.split(response, on: "\r\n"), fn(line) {
    string.length(line) >= 4
    && string.slice(line, at_index: 3, length: 1) == " "
  })
}

fn build_message(
  from_address: String,
  to_address: String,
  content: mail.Content,
) -> String {
  [
    "From: <" <> from_address <> ">",
    "To: <" <> to_address <> ">",
    "Subject: " <> content.subject,
    "MIME-Version: 1.0",
    "Content-Type: text/html; charset=UTF-8",
    "Content-Transfer-Encoding: 8bit",
    "",
    dot_stuff(content.html),
  ]
  |> string.join(with: "\r\n")
}

fn dot_stuff(body: String) -> String {
  body
  |> string.replace("\r\n", with: "\n")
  |> string.split(on: "\n")
  |> list.map(fn(line) {
    case string.starts_with(line, ".") {
      True -> "." <> line
      False -> line
    }
  })
  |> string.join(with: "\r\n")
}

fn validate_header(value: String) -> Result(Nil, mail.SendError) {
  case
    string.contains(value, "\r")
    || string.contains(value, "\n")
    || string.contains(value, "\u{0}")
  {
    True -> Error(mail.Rejected)
    False -> Ok(Nil)
  }
}
