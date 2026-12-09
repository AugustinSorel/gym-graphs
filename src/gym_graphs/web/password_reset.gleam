import gym_graphs/web/password_reset/form as password_reset_form
import gym_graphs/web/password_reset/view
import gym_graphs/web/web

pub fn view_start_page() {
  password_reset_form.start()
  |> view.start_form()
  |> view.start_page()
  |> web.document_response(200)
}
