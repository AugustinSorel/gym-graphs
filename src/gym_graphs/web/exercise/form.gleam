import formal/form.{type Form}
import gleam/list
import gleam/string
import gym_graphs/id.{type Id}
import gym_graphs/workout/tag.{type Tag}

pub type CreateExercise {
  CreateExercise(name: String, tag_ids: List(Id(Tag)))
}

pub fn create() -> Form(CreateExercise) {
  form.new({
    use name <- form.field("name", name_field())
    use tag_ids <- form.field("tag_ids", tag_ids_field())
    form.success(CreateExercise(name, tag_ids))
  })
}

pub fn update_tags() -> Form(List(Id(Tag))) {
  form.new({
    use tag_ids <- form.field("tag_ids", tag_ids_field())
    form.success(tag_ids)
  })
}

pub fn rename() -> Form(String) {
  form.new({
    use name <- form.field("name", name_field())
    form.success(name)
  })
}

fn name_field() {
  form.parse_string
  |> form.map(string.trim)
  |> form.check_not_empty
  |> form.check_string_length_less_than(100)
}

fn tag_ids_field() {
  form.parse_int
  |> form.check_int_more_than(0)
  |> form.check_int_less_than(2_147_483_648)
  |> form.map(id.from_int)
  |> form.parse_list
  |> form.map(list.unique)
}
