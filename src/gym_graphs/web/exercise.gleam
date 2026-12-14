import gym_graphs/web/exercise/view
import gym_graphs/web/web

pub fn view_page() {
  view.page()
  |> web.document_response(200)
}
