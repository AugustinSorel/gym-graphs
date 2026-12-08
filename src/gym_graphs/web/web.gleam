import gleam/bool
import gleam/http/request
import gleam/result
import lustre/element
import wisp.{type Response}

pub fn redirect(req: request.Request(a), to location: String) -> Response {
  let is_htmx_req = request.get_header(req, "hx-request") |> result.is_ok

  use <- bool.guard(
    when: is_htmx_req,
    return: wisp.response(200) |> wisp.set_header("HX-Redirect", location),
  )

  wisp.redirect(to: location)
}

pub fn html_response(a: element.Element(a), b: Int) -> Response {
  a
  |> element.to_string()
  |> wisp.html_response(b)
}

pub fn require_ok(res: Result(data, wisp.Response), next) {
  case res {
    Ok(data) -> next(data)
    Error(res) -> res
  }
}
