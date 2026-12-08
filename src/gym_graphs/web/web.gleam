import lustre/element
import wisp.{type Response}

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
