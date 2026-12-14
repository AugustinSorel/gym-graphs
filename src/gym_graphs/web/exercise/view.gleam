import formal/form.{type Form}
import gleam/bool
import gleam/int
import gleam/list
import gleam/result
import gleam/string
import gym_graphs/id
import gym_graphs/web/exercise/form.{type CreateExercise} as _
import gym_graphs/web/layout
import gym_graphs/web/ui
import gym_graphs/workout/tag.{type Tag}
import lustre/attribute
import lustre/element.{type Element}
import lustre/element/html

pub fn page(exercise_count: Int, tags: List(Tag)) -> Element(a) {
  page_layout([
    html.header([attribute.class("grid grid-cols-[1fr_auto] gap-4")], [
      html.h1([attribute.class("text-outline uppercase text-sm")], [
        html.text("exercises (" <> int.to_string(exercise_count) <> ")"),
      ]),
      ui.link([attribute.href("/exercises/new")], [html.text("+ add")]),
      case tags {
        [] -> element.none()
        _ ->
          html.details([attribute.class("col-span-2 space-y-4")], [
            html.summary(
              [
                attribute.class(
                  "cursor-pointer text-outline text-xs select-none outline-none focus-visible:ring-3 focus-visible:ring-offset-4 focus-visible:ring-offset-surface",
                ),
              ],
              [html.text("filters")],
            ),
            html.fieldset(
              [
                attribute.class(
                  "border-b-2 border-outline/50 border-dotted pb-6",
                ),
              ],
              [
                html.legend([attribute.class("sr-only")], [html.text("tags")]),
                html.div(
                  [attribute.class("flex flex-wrap gap-2")],
                  list.map(tags, tag_option(_, "filter_tag_ids", False)),
                ),
              ],
            ),
          ])
      },
    ]),
  ])
}

pub fn create_page(form: Form(CreateExercise), tags: List(Tag)) -> Element(a) {
  page_layout([
    html.h1([attribute.class("font-semibold text-3xl")], [
      html.text("new exercise"),
    ]),
    create_form(form, tags),
  ])
}

pub fn create_form(form: Form(CreateExercise), tags: List(Tag)) -> Element(a) {
  let selected_ids =
    form.field_values(form, "tag_ids") |> list.filter_map(int.parse)
  let name_error = list.first(form.field_error_messages(form, "name"))
  let root_error = list.first(form.field_error_messages(form, "root"))

  html.form(
    [
      attribute.action("/exercises"),
      attribute.method("post"),
      attribute.attribute("hx-post", "/exercises"),
      attribute.attribute("hx-disable", "find button[type='submit']"),
      attribute.attribute("hx-indicator", "find button[type='submit']"),
      attribute.attribute("hx-swap", "outerHTML"),
      attribute.class("flex flex-col gap-10"),
    ],
    [
      html.label(
        [attribute.class("grid gap-2 has-[>[aria-invalid=true]]:text-error")],
        [
          html.span([attribute.class("text-outline text-sm")], [
            html.text("exercise name"),
          ]),
          ui.input([
            attribute.type_("text"),
            attribute.name("name"),
            attribute.value(form.field_value(form, "name")),
            attribute.placeholder("bench press"),
            attribute.autocomplete("off"),
            attribute.required(True),
            attribute.maxlength(99),
            attribute.aria_invalid(
              string.lowercase(bool.to_string(result.is_ok(name_error))),
            ),
            attribute.attribute("autofocus", ""),
          ]),
          field_error(form, "name"),
        ],
      ),
      case tags {
        [] -> element.none()
        _ ->
          html.fieldset([attribute.class("grid gap-3")], [
            html.legend([attribute.class("text-outline text-sm mb-3")], [
              html.text("tags"),
            ]),
            html.div(
              [attribute.class("flex flex-wrap gap-2")],
              list.map(tags, fn(tag) {
                tag_option(
                  tag,
                  "tag_ids",
                  list.contains(selected_ids, id.to_int(tag.id)),
                )
              }),
            ),
          ])
      },
      field_error(form, "tag_ids"),
      case root_error {
        Ok(message) ->
          ui.alert(ui.AlertError, [], [
            ui.alert_title(html.text("Could not create your exercise")),
            ui.alert_description([], html.text(message)),
          ])
        Error(_) -> element.none()
      },
      ui.button(
        ui.ButtonPrimary,
        [
          attribute.type_("submit"),
        ],
        [html.text("save"), ui.spinner()],
      ),
      ui.link([attribute.href("/exercises"), attribute.class("ml-auto")], [
        html.text("cancel"),
      ]),
    ],
  )
}

fn field_error(form: Form(CreateExercise), field: String) -> Element(a) {
  case list.first(form.field_error_messages(form, field)) {
    Ok(message) ->
      html.p([attribute.role("alert"), attribute.class("text-error text-sm")], [
        html.text(message),
      ])
    Error(_) -> element.none()
  }
}

fn tag_option(tag: Tag, field_name: String, checked: Bool) -> Element(a) {
  html.label(
    [
      attribute.class(
        "border-2 border-on-surface px-3 py-1 text-sm cursor-pointer has-[:checked]:bg-on-surface has-[:checked]:text-surface hover:bg-on-surface/10 transition-colors has-[:focus-visible]:ring-4 ring-on-surface ring-offset-2 ring-offset-surface",
      ),
    ],
    [
      html.input([
        attribute.type_("checkbox"),
        attribute.name(field_name),
        attribute.value(int.to_string(id.to_int(tag.id))),
        attribute.checked(checked),
        attribute.class("sr-only"),
      ]),
      html.text(" " <> tag.name),
    ],
  )
}

fn page_layout(children: List(Element(a))) -> Element(a) {
  layout.document([
    ui.nav_bar("/exercises"),
    html.main(
      [
        attribute.class(
          "flex flex-col py-10 px-5 lg:px-10 gap-10 lg:gap-20 max-w-3xl mx-auto my-10 lg:my-20",
        ),
      ],
      children,
    ),
  ])
}
