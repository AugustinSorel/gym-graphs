import formal/form.{type Form}
import gleam/bool
import gleam/int
import gleam/list
import gleam/option
import gleam/result
import gleam/string
import gym_graphs/id.{type Id}
import gym_graphs/web/layout
import gym_graphs/web/ui
import gym_graphs/workout/tag.{type Tag}
import lustre/attribute
import lustre/element.{type Element}
import lustre/element/html

pub fn page(children: Element(a)) -> Element(a) {
  layout.document([
    ui.nav_bar("/account"),
    html.main(
      [
        attribute.class(
          "flex flex-col py-10 px-5 lg:px-10 gap-20 max-w-3xl mx-auto my-10 lg:my-20",
        ),
      ],
      [children],
    ),
  ])
}

pub fn tag_not_found_page() -> Element(a) {
  page(
    html.section([attribute.class("space-y-5")], [
      html.h1([attribute.class("font-semibold text-3xl")], [
        html.text("Tag not found"),
      ]),
      html.p([attribute.class("text-outline text-balance")], [
        html.text(
          "This tag may have been removed or is not available to your account.",
        ),
      ]),
      ui.link([attribute.href("/account")], [html.text("Back to account")]),
    ]),
  )
}

pub fn create_tag_form(form: Form(String)) -> Element(a) {
  let root_error = list.first(form.field_error_messages(form, "root"))

  html.form(
    [
      attribute.action("/tags/new"),
      attribute.method("post"),
      attribute.attribute("hx-post", "/tags/new"),
      attribute.attribute("hx-disable", "find button[type='submit']"),
      attribute.attribute("hx-indicator", "find button[type='submit']"),
      attribute.attribute("hx-swap", "outerHTML"),
      attribute.class("flex flex-col gap-10"),
    ],
    [
      html.h1([attribute.class("font-semibold text-3xl")], [
        html.text("create exercise tag"),
      ]),
      name_field(form),
      case root_error {
        Ok(message) ->
          ui.alert(ui.AlertError, [], [
            ui.alert_title(html.text("Could not create your tag")),
            ui.alert_description([], html.text(message)),
          ])
        Error(_) -> element.none()
      },
      ui.button(ui.ButtonPrimary, [attribute.type_("submit")], [
        html.text("create tag"),
        ui.spinner(),
      ]),
      ui.link([attribute.href("/account"), attribute.class("ml-auto")], [
        html.text("cancel"),
      ]),
    ],
  )
}

pub fn edit_name_form(form: Form(String), tag_id: Id(Tag)) -> Element(a) {
  let path = "/tags/" <> int.to_string(id.to_int(tag_id)) <> "/name"
  let root_error = list.first(form.field_error_messages(form, "root"))

  html.form(
    [
      attribute.action(path),
      attribute.method("post"),
      attribute.attribute("hx-patch", path),
      attribute.attribute("hx-disable", "find button[type='submit']"),
      attribute.attribute("hx-indicator", "find button[type='submit']"),
      attribute.attribute("hx-swap", "outerHTML"),
      attribute.class("flex flex-col gap-10"),
    ],
    [
      html.h1([attribute.class("font-semibold text-3xl")], [
        html.text("rename tag"),
      ]),
      name_field(form),
      case root_error {
        Ok(message) ->
          ui.alert(ui.AlertError, [], [
            ui.alert_title(html.text("Could not rename your tag")),
            ui.alert_description([], html.text(message)),
          ])
        Error(_) -> element.none()
      },
      ui.button(ui.ButtonPrimary, [attribute.type_("submit")], [
        html.text("save"),
        ui.spinner(),
      ]),
      ui.link([attribute.href("/account"), attribute.class("ml-auto")], [
        html.text("cancel"),
      ]),
    ],
  )
}

pub fn confirm_delete_form(
  tag: Tag,
  error: option.Option(String),
) -> Element(a) {
  let path = "/tags/" <> int.to_string(id.to_int(tag.id))

  html.form(
    [
      attribute.action(path),
      attribute.method("post"),
      attribute.attribute("hx-delete", path),
      attribute.attribute("hx-disable", "find button[type='submit']"),
      attribute.attribute("hx-indicator", "find button[type='submit']"),
      attribute.attribute("hx-swap", "outerHTML"),
      attribute.class("flex flex-col gap-10"),
    ],
    [
      html.h1([attribute.class("font-semibold text-3xl")], [
        html.text("remove tag"),
      ]),
      html.p([attribute.class("text-outline")], [
        html.text("Are you sure you want to remove the tag "),
        html.strong([attribute.class("text-on-surface")], [
          html.text(tag.name),
        ]),
        html.text("? This action cannot be undone."),
      ]),
      ui.button(ui.ButtonDestroy, [attribute.type_("submit")], [
        html.text("yes, remove tag"),
        ui.spinner(),
      ]),
      case error {
        option.Some(message) ->
          ui.alert(ui.AlertError, [], [
            ui.alert_title(html.text("Could not remove your tag")),
            ui.alert_description([], html.text(message)),
          ])
        option.None -> element.none()
      },
      ui.link([attribute.href("/account"), attribute.class("ml-auto")], [
        html.text("cancel"),
      ]),
    ],
  )
}

fn name_field(form: Form(String)) -> Element(a) {
  let name_error = list.first(form.field_error_messages(form, "name"))

  html.label(
    [attribute.class("grid gap-2 has-[>[aria-invalid=true]]:text-error")],
    [
      html.span([attribute.class("text-outline text-sm")], [
        html.text("tag name"),
      ]),
      ui.input([
        attribute.type_("text"),
        attribute.name("name"),
        attribute.value(form.field_value(form, "name")),
        attribute.placeholder("e.g. legs, push, cardio"),
        attribute.autocomplete("off"),
        attribute.required(True),
        attribute.maxlength(99),
        attribute.aria_invalid(
          string.lowercase(bool.to_string(result.is_ok(name_error))),
        ),
      ]),
      case name_error {
        Ok(message) ->
          html.p(
            [attribute.role("alert"), attribute.class("text-error text-sm")],
            [html.text(message)],
          )
        Error(_) -> element.none()
      },
    ],
  )
}
