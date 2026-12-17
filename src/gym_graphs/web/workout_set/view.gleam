import gleam/float
import gleam/int
import gleam/list
import gleam/option.{type Option, None, Some}
import gym_graphs/id.{type Id}
import gym_graphs/web/layout
import gym_graphs/web/ui
import gym_graphs/web/workout_set/form.{type EditForm, type Row, type SetsForm}
import gym_graphs/weight.{type WeightUnit}
import gym_graphs/workout/exercise
import gym_graphs/workout/workout_set
import lustre/attribute
import lustre/element.{type Element}
import lustre/element/html

pub fn page(
  form: SetsForm,
  exercise_id: Id(exercise.Exercise),
  unit: WeightUnit,
) -> Element(a) {
  page_layout([
    html.h1([attribute.class("font-semibold text-3xl")], [
      html.text("new sets"),
    ]),
    set_form(form, exercise_id, unit),
  ])
}

pub fn set_form(
  form: SetsForm,
  exercise_id: Id(exercise.Exercise),
  unit: WeightUnit,
) -> Element(a) {
  let exercise_path = "/exercises/" <> int.to_string(id.to_int(exercise_id))
  let path = exercise_path <> "/sets"

  html.form(
    [
      attribute.id("workout-sets-form"),
      attribute.action(path),
      attribute.method("post"),
      attribute.attribute("hx-post", path),
      attribute.attribute("hx-target", "this"),
      attribute.attribute("hx-swap", "outerHTML"),
      attribute.attribute("hx-disable", "find button[type='submit']"),
      attribute.attribute("hx-indicator", "find button[type='submit']"),
      attribute.attribute("hx-sync", "this:drop"),
      attribute.attribute(
        "hx-on:htmx:after-swap",
        "this.querySelectorAll('[data-set-number]').forEach(function(number, index) { number.textContent = String(index + 1); });",
      ),
      attribute.class("flex flex-col gap-10"),
    ],
    list.append(
      list.index_map(form.rows, fn(row, index) { set_row(index, row, unit) }),
      [
        html.input([
          attribute.type_("hidden"),
          attribute.name("weight_unit"),
          attribute.value(weight.unit_abbreviation(unit)),
        ]),
        case form.error {
          Some(message) ->
            ui.alert(ui.AlertError, [], [
              ui.alert_title(html.text("something went wrong")),
              ui.alert_description([], html.text(message)),
            ])
          None -> element.none()
        },
        ui.link(
          [
            attribute.href(path <> "/row"),
            attribute.class("ml-auto text-outline mb-10"),
            attribute.attribute("hx-get", path <> "/row"),
            attribute.attribute("hx-target", "this"),
            attribute.attribute("hx-swap", "beforebegin"),
            attribute.attribute("hx-include", "none"),
            attribute.attribute(
              "hx-vals",
              "js:{index: this.closest('form').querySelectorAll('[data-set-row]').length, weight_unit: this.closest('form').querySelector('input[name=weight_unit]').value}",
            ),
            attribute.attribute("hx-sync", "closest form:drop"),
            attribute.attribute(
              "hx-on:click",
              "if (this.closest('form').querySelectorAll('[data-set-row]').length >= 20) { event.preventDefault(); event.stopImmediatePropagation(); }",
            ),
            attribute.attribute(
              "hx-on:htmx:config-request",
              "if (this.closest('form').querySelectorAll('[data-set-row]').length >= 20) event.preventDefault();",
            ),
          ],
          [html.text("add set")],
        ),
        ui.button(ui.ButtonPrimary, [attribute.type_("submit")], [
          html.text("save"),
          ui.spinner(),
        ]),
        ui.link([attribute.href(exercise_path), attribute.class("ml-auto")], [
          html.text("cancel"),
        ]),
      ],
    ),
  )
}

pub fn edit_page(
  form: EditForm,
  exercise_id: Id(exercise.Exercise),
  set_id: Id(workout_set.Set),
  unit: WeightUnit,
) -> Element(a) {
  page_layout([
    html.h1([attribute.class("font-semibold text-3xl")], [html.text("edit set")]),
    edit_form(form, exercise_id, set_id, unit),
  ])
}

pub fn edit_form(
  form: EditForm,
  exercise_id: Id(exercise.Exercise),
  set_id: Id(workout_set.Set),
  unit: WeightUnit,
) -> Element(a) {
  let exercise_path = "/exercises/" <> int.to_string(id.to_int(exercise_id))
  let path = exercise_path <> "/sets/" <> int.to_string(id.to_int(set_id))
  html.form(
    [
      attribute.id("workout-set-edit-form"),
      attribute.action(path),
      attribute.method("post"),
      attribute.attribute("hx-patch", path),
      attribute.attribute("hx-target", "this"),
      attribute.attribute("hx-swap", "outerHTML"),
      attribute.attribute("hx-disable", "find button[type='submit']"),
      attribute.attribute("hx-indicator", "find button[type='submit']"),
      attribute.attribute("hx-sync", "this:drop"),
      attribute.class("flex flex-col gap-10"),
    ],
    [
      html.input([
        attribute.type_("hidden"),
        attribute.name("weight_unit"),
        attribute.value(weight.unit_abbreviation(unit)),
      ]),
      set_fields(form.row, unit, float.to_string(form.edit_weight_limit(unit))),
      html.label(
        [
          attribute.class(
            "grid gap-2 min-w-0 has-[>[aria-invalid=true]]:text-error",
          ),
        ],
        [
          html.span([attribute.class("text-outline text-sm pb-2")], [
            html.text("done at (UTC):"),
          ]),
          html.input([
            attribute.type_("datetime-local"),
            attribute.name("done_at"),
            attribute.value(form.done_at),
            attribute.required(True),
            attribute.attribute("step", "any"),
            attribute.attribute("min", "0001-01-01T00:00"),
            attribute.attribute("max", "9999-12-31T23:59:59.999"),
            attribute.aria_invalid(case form.done_at_error {
              Some(_) -> "true"
              None -> "false"
            }),
            attribute.class(
              "border-y-2 border-dotted border-outline p-2 bg-transparent w-full min-w-0 focus-visible:outline-none",
            ),
          ]),
          case form.done_at_error {
            Some(message) ->
              html.p(
                [
                  attribute.role("alert"),
                  attribute.class("text-error text-sm"),
                ],
                [html.text(message)],
              )
            None -> element.none()
          },
        ],
      ),
      case form.error {
        Some(message) ->
          ui.alert(ui.AlertError, [], [
            ui.alert_description([], html.text(message)),
          ])
        None -> element.none()
      },
      ui.button(ui.ButtonPrimary, [attribute.type_("submit")], [
        html.text("save"),
        ui.spinner(),
      ]),
      ui.link([attribute.href(exercise_path), attribute.class("ml-auto")], [
        html.text("cancel"),
      ]),
    ],
  )
}

pub fn confirm_delete_page(
  exercise_id: Id(exercise.Exercise),
  set_id: Id(workout_set.Set),
  error: Option(String),
) -> Element(a) {
  page_layout([
    html.h1([attribute.class("font-semibold text-3xl")], [
      html.text("remove set"),
    ]),
    confirm_delete_form(exercise_id, set_id, error),
  ])
}

pub fn confirm_delete_form(
  exercise_id: Id(exercise.Exercise),
  set_id: Id(workout_set.Set),
  error: Option(String),
) -> Element(a) {
  let exercise_path = "/exercises/" <> int.to_string(id.to_int(exercise_id))
  let path = exercise_path <> "/sets/" <> int.to_string(id.to_int(set_id))
  html.form(
    [
      attribute.id("workout-set-delete-form"),
      attribute.attribute("hx-delete", path),
      attribute.attribute("hx-target", "this"),
      attribute.attribute("hx-swap", "outerHTML"),
      attribute.attribute("hx-disable", "find button[type='submit']"),
      attribute.attribute("hx-indicator", "find button[type='submit']"),
      attribute.attribute("hx-sync", "this:drop"),
      attribute.class("flex flex-col gap-10"),
    ],
    [
      html.p([attribute.class("text-outline")], [
        html.text(
          "Are you sure you want to remove this set? This action cannot be undone.",
        ),
      ]),
      case error {
        Some(message) ->
          ui.alert(ui.AlertError, [], [
            ui.alert_title(html.text("removing set failed")),
            ui.alert_description([], html.text(message)),
          ])
        None -> element.none()
      },
      ui.button(ui.ButtonDestroy, [attribute.type_("submit")], [
        html.text("yes, remove set"),
        ui.spinner(),
      ]),
      ui.link([attribute.href(exercise_path), attribute.class("ml-auto")], [
        html.text("cancel"),
      ]),
    ],
  )
}

pub fn set_row(index: Int, row: Row, unit: WeightUnit) -> Element(a) {
  html.fieldset(
    [
      attribute.attribute("data-set-row", ""),
      attribute.class("min-w-0 space-y-10 mt-10 first:mt-0"),
    ],
    [
      html.header(
        [
          attribute.class(
            "flex items-center justify-between border-b-4 border-on-surface pb-2",
          ),
        ],
        [
          html.legend([attribute.class("uppercase text-outline text-sm")], [
            html.text("set "),
            html.span([attribute.attribute("data-set-number", "")], [
              html.text(int.to_string(index + 1)),
            ]),
          ]),
          ui.button(
            ui.ButtonGhost,
            [
              attribute.type_("button"),
              attribute.class("size-9 p-0 text-outline font-normal"),
              attribute.aria_label("remove set"),
              attribute.attribute(
                "hx-on:click",
                "var form = this.closest('form'); this.closest('[data-set-row]').remove(); form.querySelectorAll('[data-set-number]').forEach(function(number, index) { number.textContent = String(index + 1); });",
              ),
            ],
            [html.text("x")],
          ),
        ],
      ),
      set_fields(row, unit, "1000"),
    ],
  )
}

fn set_fields(row: Row, unit: WeightUnit, max_weight: String) -> Element(a) {
  element.fragment([
    number_field(
      "weight",
      element.fragment([
        html.text("weight ("),
        html.abbr(
          [
            attribute.title(weight.unit_name(unit)),
            attribute.class("no-underline"),
          ],
          [html.text(weight.unit_abbreviation(unit))],
        ),
        html.text("):"),
      ]),
      row.weight,
      case unit {
        weight.Kg -> "80"
        weight.Lbs -> "176"
      },
      row.weight_error,
      "0.001",
      max_weight,
      "any",
    ),
    number_field(
      "repetitions",
      html.text("repetitions:"),
      row.repetitions,
      "10",
      row.repetitions_error,
      "1",
      "999",
      "1",
    ),
  ])
}

fn number_field(
  name: String,
  label: Element(a),
  value: String,
  placeholder: String,
  error: Option(String),
  min: String,
  max: String,
  step: String,
) -> Element(a) {
  html.label(
    [attribute.class("grid gap-2 has-[[aria-invalid=true]]:text-error")],
    [
      html.span([attribute.class("text-outline text-sm pb-2")], [label]),
      html.div(
        [
          attribute.class(
            "border-y-2 border-dotted border-outline flex items-center",
          ),
        ],
        [
          ui.input([
            attribute.type_("number"),
            attribute.name(name),
            attribute.value(value),
            attribute.placeholder(placeholder),
            attribute.autocomplete("off"),
            attribute.required(True),
            attribute.attribute("min", min),
            attribute.attribute("max", max),
            attribute.attribute("step", step),
            attribute.attribute("inputmode", case name {
              "weight" -> "decimal"
              _ -> "numeric"
            }),
            attribute.aria_invalid(case error {
              Some(_) -> "true"
              None -> "false"
            }),
            attribute.class("border-none flex-1 min-w-0 p-2"),
          ]),
          increment_button(name, "-", "-1"),
          increment_button(name, "+", "1"),
        ],
      ),
      case error {
        Some(message) ->
          html.p(
            [attribute.role("alert"), attribute.class("text-error text-sm")],
            [
              html.text(message),
            ],
          )
        None -> element.none()
      },
    ],
  )
}

fn increment_button(name: String, symbol: String, delta: String) -> Element(a) {
  ui.button(
    ui.ButtonGhost,
    [
      attribute.type_("button"),
      attribute.aria_label(symbol <> " 1 " <> name),
      attribute.class("border-l-2 border-outline border-dotted"),
      attribute.attribute(
        "hx-on:click",
        "var input = this.parentElement.querySelector('input'); var value = input.value === '' ? 0 : Number(input.value); if (!Number.isFinite(value)) return; var next = value + ("
          <> delta
          <> "); "
          <> case name {
          "weight" -> "next = Number(next.toFixed(12)); "
          _ -> "next = Math.round(next); "
        }
          <> "input.value = String(Math.min(Number(input.max), Math.max(Number(input.min), next))); input.dispatchEvent(new Event('input', {bubbles: true})); input.dispatchEvent(new Event('change', {bubbles: true}));",
      ),
    ],
    [html.text(symbol)],
  )
}

pub fn error_page(message: String) -> Element(a) {
  page_layout([
    html.h1([attribute.class("font-semibold text-3xl")], [
      html.text("Could not load the set form"),
    ]),
    ui.alert(ui.AlertError, [], [ui.alert_description([], html.text(message))]),
    ui.link([attribute.href("/exercises")], [html.text("back to exercises")]),
  ])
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
