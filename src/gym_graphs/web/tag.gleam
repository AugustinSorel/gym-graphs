import gym_graphs/web/tag/form as tag_form
import gym_graphs/web/tag/view
import gym_graphs/web/web

pub fn view_create_page() {
  tag_form.create()
  |> view.create_tag_form()
  |> view.create_tag_page()
  |> web.document_response(200)
}
