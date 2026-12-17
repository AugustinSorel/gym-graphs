import formal/form.{type Form}
import gleam/bool
import gleam/int
import gleam/list
import gleam/option
import gleam/result
import gleam/string
import gleam/uri
import gym_graphs/id
import gym_graphs/identity/account.{
  type Name, type OneRepMaxAlgorithm, type Profile,
}
import gym_graphs/identity/email
import gym_graphs/web/account/form as account_form
import gym_graphs/web/layout
import gym_graphs/web/ui
import gym_graphs/weight.{type WeightUnit}
import gym_graphs/workout/tag.{type Page, type Tag}
import lustre/attribute
import lustre/element.{type Element}
import lustre/element/html

pub fn page(profile: Profile, tags: Page) -> Element(a) {
  let name = account.name_to_string(profile.name)
  let email_address = email.to_string(profile.email_address)

  layout.document([
    ui.nav_bar("/account"),
    html.main(
      [
        attribute.class(
          "flex flex-col py-10 px-5 lg:px-10 gap-20 max-w-3xl mx-auto my-10 lg:my-20",
        ),
      ],
      [
        html.header([attribute.class("space-y-1")], [
          html.span(
            [
              attribute.class(
                "uppercase size-16 mb-5 text-xl bg-on-surface text-surface flex items-center justify-center font-semibold row-span-2",
              ),
              attribute.aria_hidden(True),
            ],
            [
              html.text(string.slice(from: name, at_index: 0, length: 2)),
            ],
          ),
          html.h1(
            [attribute.class("capitalize font-semibold text-3xl break-all")],
            [html.text(name)],
          ),
          html.p([attribute.class("text-sm text-outline break-all")], [
            html.text(email_address),
          ]),
        ]),
        html.section([], [
          html.h2(
            [
              attribute.class(
                "uppercase text-outline border-b-4 border-on-surface text-sm pb-2 w-full",
              ),
            ],
            [html.text("profile")],
          ),
          html.dl([], [
            html.div(
              [
                attribute.class(
                  "space-y-1 py-7 border-b-2 border-dotted border-outline/50",
                ),
              ],
              [
                html.dt([attribute.class("text-outline text-sm")], [
                  html.text("email"),
                ]),
                html.dd([attribute.class("break-all")], [
                  html.text(email_address),
                ]),
              ],
            ),
            html.div(
              [
                attribute.class(
                  "grid grid-cols-1 lg:grid-cols-[1fr_auto] gap-x-3 gap-y-1 py-7 border-b-2 border-dotted border-outline/50",
                ),
              ],
              [
                html.dt([attribute.class("text-outline text-sm")], [
                  html.text("name"),
                ]),
                html.dd(
                  [attribute.class("capitalize break-all lg:col-start-1")],
                  [
                    html.text(name),
                  ],
                ),
                html.dd(
                  [
                    attribute.class(
                      "mt-2 justify-self-end lg:col-start-2 lg:row-start-1 lg:row-span-2 lg:self-center lg:mt-0",
                    ),
                  ],
                  [
                    ui.link([attribute.href("/account/name")], [
                      html.text("edit"),
                    ]),
                  ],
                ),
              ],
            ),
          ]),
        ]),
        html.section([], [
          html.h2(
            [
              attribute.class(
                "uppercase text-outline border-b-4 border-on-surface text-sm pb-2 w-full",
              ),
            ],
            [html.text("security")],
          ),
          update_password_row(option.None),
          html.div(
            [
              attribute.class(
                "grid grid-cols-1 lg:grid-cols-[1fr_auto] gap-3 py-7 border-b-2 border-dotted border-outline/50 items-center",
              ),
            ],
            [
              html.div([attribute.class("space-y-1")], [
                html.p([attribute.class("text-outline text-sm")], [
                  html.text("session"),
                ]),
                html.p([attribute.class("text-balance")], [
                  html.text("sign out from this current device."),
                ]),
              ]),
              ui.button(
                ui.ButtonPrimary,
                [
                  attribute.type_("button"),
                  attribute.class("w-auto justify-self-end"),
                  attribute.attribute("hx-post", "/sign-out"),
                  attribute.attribute("hx-disable", "this"),
                  attribute.attribute("hx-indicator", "this"),
                  attribute.attribute("hx-swap", "none"),
                ],
                [html.text("sign out"), ui.spinner()],
              ),
            ],
          ),
        ]),
        html.section([], [
          html.h2(
            [
              attribute.class(
                "uppercase text-outline border-b-4 border-on-surface text-sm pb-2 w-full",
              ),
            ],
            [html.text("preferences")],
          ),
          account_form.weight_unit()
            |> form.add_values([
              #("weight_unit", weight.unit_abbreviation(profile.weight_unit)),
            ])
            |> weight_unit_form(),
          theme_preference_row(),
          one_rep_max_algorithm_row(profile.one_rep_max_algorithm),
        ]),
        html.section([], [
          html.h2(
            [
              attribute.class(
                "uppercase text-outline border-b-4 border-on-surface text-sm pb-2 w-full",
              ),
            ],
            [html.text("tags")],
          ),
          tags_section(tags),
        ]),
        html.section([], [
          html.h2(
            [
              attribute.class(
                "uppercase text-outline border-b-4 border-on-surface text-sm pb-2 w-full",
              ),
            ],
            [html.text("danger zone")],
          ),
          delete_account_row(option.None),
        ]),
      ],
    ),
  ])
}

pub fn weight_unit_form(form: Form(WeightUnit)) -> Element(a) {
  let error =
    list.append(
      form.field_error_messages(form, "weight_unit"),
      form.field_error_messages(form, "root"),
    )
    |> list.first()

  html.form(
    [
      attribute.attribute("hx-patch", "/account/weight-unit"),
      attribute.attribute("hx-trigger", "change"),
      attribute.attribute("hx-swap", "outerHTML"),
      attribute.attribute("hx-disable", "find input"),
      attribute.class(
        "grid grid-cols-1 lg:grid-cols-[1fr_auto] gap-3 py-7 border-b-2 border-dotted border-outline/50 items-center",
      ),
    ],
    [
      html.p([attribute.class("text-outline text-sm")], [
        html.text("weight unit"),
      ]),
      ui.segmented_radio(
        attrs: [
          attribute.class("justify-self-end"),
        ],
        label: "Weight unit",
        name: "weight_unit",
        selected: form.field_value(form, "weight_unit"),
        options: ["kg", "lbs"],
      ),
      case error {
        Ok(message) ->
          ui.alert(ui.AlertError, [attribute.class("lg:col-span-2")], [
            ui.alert_title(html.text("Could not update weight unit")),
            ui.alert_description([], html.text(message)),
          ])
        Error(Nil) -> element.none()
      },
    ],
  )
}

fn one_rep_max_algorithm_row(algorithm: OneRepMaxAlgorithm) -> Element(a) {
  let value = account.one_rep_max_algorithm_to_string(algorithm)
  html.div(
    [
      attribute.class(
        "py-7 border-b-2 border-dotted border-outline/50 space-y-5",
      ),
    ],
    [
      account_form.one_rep_max_algorithm()
        |> form.add_values([#("one_rep_max_algorithm", value)])
        |> one_rep_max_algorithm_form(),
      html.figure([attribute.class("space-y-2")], [
        html.div(
          [
            attribute.id("one-rep-max-chart"),
            attribute.class("w-full h-48"),
            attribute.attribute("data-one-rep-max-algorithm", value),
          ],
          [],
        ),
        html.figcaption([attribute.class("text-sm text-outline sr-only")], [
          html.text("Formula comparison using sample sets."),
        ]),
      ]),
    ],
  )
}

pub fn one_rep_max_algorithm_form(
  form: Form(OneRepMaxAlgorithm),
) -> Element(a) {
  let error =
    list.append(
      form.field_error_messages(form, "one_rep_max_algorithm"),
      form.field_error_messages(form, "root"),
    )
    |> list.first()

  html.form(
    [
      attribute.attribute("hx-patch", "/account/one-rep-max-algorithm"),
      attribute.attribute("hx-trigger", "change"),
      attribute.attribute("hx-swap", "outerHTML"),
      attribute.attribute("hx-disable", "find select"),
      attribute.class(
        "grid grid-cols-1 lg:grid-cols-[1fr_auto] gap-3 items-center",
      ),
    ],
    [
      html.label(
        [
          attribute.for("one-rep-max-algorithm"),
          attribute.class("text-outline text-sm"),
        ],
        [html.text("one rep max algorithm")],
      ),
      ui.select(
        [
          attribute.id("one-rep-max-algorithm"),
          attribute.name("one_rep_max_algorithm"),
          attribute.class("justify-self-end"),
        ],
        list.map(account.one_rep_max_algorithms, fn(algorithm) {
          let value = account.one_rep_max_algorithm_to_string(algorithm)
          html.option(
            [
              attribute.value(value),
              attribute.selected(
                value == form.field_value(form, "one_rep_max_algorithm"),
              ),
            ],
            value,
          )
        }),
      ),
      case error {
        Ok(message) ->
          ui.alert(ui.AlertError, [attribute.class("lg:col-span-2")], [
            ui.alert_title(html.text("Could not update one rep max algorithm")),
            ui.alert_description([], html.text(message)),
          ])
        Error(Nil) -> element.none()
      },
    ],
  )
}

fn theme_preference_row() -> Element(a) {
  html.div(
    [
      attribute.class(
        "grid grid-cols-1 lg:grid-cols-[1fr_auto] gap-3 py-7 border-b-2 border-dotted border-outline/50 items-center",
      ),
    ],
    [
      html.div([attribute.class("space-y-1")], [
        html.p([attribute.class("text-outline text-sm")], [html.text("theme")]),
        html.p(
          [attribute.id("theme-help"), attribute.class("text-sm text-outline")],
          [html.text("Saved on this browser.")],
        ),
      ]),
      ui.segmented_radio(
        attrs: [
          attribute.attribute("aria-describedby", "theme-help"),
          attribute.class("justify-self-end"),
        ],
        label: "Theme",
        name: "theme",
        selected: "system",
        options: ["system", "light", "dark"],
      ),
    ],
  )
}

pub fn tags_section(tags: Page) -> Element(a) {
  case tags.total_count {
    0 ->
      html.div(
        [
          attribute.class(
            "py-12 border-b-2 border-dotted border-outline/50 gap-5 flex flex-col items-center text-center",
          ),
        ],
        [
          html.span(
            [
              attribute.aria_hidden(True),
              attribute.class(
                "bg-surface-container rounded-md size-12 flex items-center justify-center text-2xl text-outline",
              ),
            ],
            [html.text("0")],
          ),
          html.h3([attribute.class("uppercase font-semibold")], [
            html.text("no tags yet"),
          ]),
          html.p(
            [attribute.class("text-balance text-outline text-sm max-w-sm")],
            [
              html.text("Add your first tag and start sorting your exercises"),
            ],
          ),
          ui.link([attribute.href("/tags/new")], [
            html.text("+ add tag"),
          ]),
        ],
      )
    _ ->
      element.fragment([
        html.header(
          [attribute.class("pt-7 pb-3 flex items-center justify-between")],
          [
            html.span([attribute.class("text-outline text-sm")], [
              html.text("tags (" <> int.to_string(tags.total_count) <> ")"),
            ]),
            ui.link([attribute.href("/tags/new")], [html.text("+ add")]),
          ],
        ),
        html.ol(
          [
            attribute.id("tags-list"),
            attribute.class("list-none [counter-reset:tags-list]"),
            attribute.attribute("aria-live", "polite"),
          ],
          [tags_rows(tags)],
        ),
      ])
  }
}

pub fn tags_rows(tags: Page) -> Element(a) {
  element.fragment(
    list.append(list.map(tags.rows, tag_item), [
      case tags.next_cursor {
        option.None -> element.none()
        option.Some(cursor) ->
          html.li(
            [attribute.id("tags-load-more"), attribute.class("list-none")],
            [
              html.div(
                [
                  attribute.class(
                    "py-3 flex justify-center [.htmx-request_&]:hidden",
                  ),
                ],
                [
                  ui.button(
                    ui.ButtonLink,
                    [
                      attribute.type_("button"),
                      attribute.attribute(
                        "hx-get",
                        "/account/tags?cursor="
                          <> int.to_string(id.to_int(cursor.id))
                          <> "&after_name="
                          <> uri.percent_encode(cursor.name),
                      ),
                      attribute.attribute("hx-target", "#tags-load-more"),
                      attribute.attribute("hx-swap", "outerHTML"),
                      attribute.attribute("hx-include", "none"),
                      attribute.attribute("hx-disable", "this"),
                      attribute.attribute("hx-indicator", "#tags-load-more"),
                      attribute.class("text-outline font-normal no-underline"),
                    ],
                    [html.text("load more")],
                  ),
                ],
              ),
              ..list.repeat(
                html.div(
                  [
                    attribute.aria_hidden(True),
                    attribute.class(
                      "hidden [.htmx-request_&]:block animate-pulse h-12 border-b-2 border-dotted border-outline/50",
                    ),
                  ],
                  [],
                ),
                times: 3,
              )
            ],
          )
      },
    ]),
  )
}

pub fn tags_error(message: String) -> Element(a) {
  html.li([attribute.class("list-none py-3 text-sm text-center space-y-2")], [
    html.p([attribute.role("alert"), attribute.class("text-error")], [
      html.text(message),
    ]),
    ui.link([attribute.href("/account")], [html.text("Reload account")]),
  ])
}

fn tag_item(tag: Tag) -> Element(a) {
  let tag_id = int.to_string(id.to_int(tag.id))
  let popover_id = "tag-menu-" <> tag_id
  let anchor_name = "--tag-anchor-" <> tag_id

  html.li(
    [
      attribute.class(
        "border-b-2 border-dotted border-outline/50 py-3 [counter-increment:tags-list] grid grid-cols-[auto_1fr_auto] items-center gap-2 before:content-[counter(tags-list)_'.'] before:text-outline before:text-sm",
      ),
    ],
    [
      html.span([attribute.class("min-w-0 break-all")], [html.text(tag.name)]),
      ui.button(
        ui.ButtonGhost,
        [
          attribute.type_("button"),
          attribute.class("size-10 text-outline"),
          attribute.popovertarget(popover_id),
          attribute.aria_label("Tag options"),
          attribute.style("anchor-name", anchor_name),
        ],
        [html.text("\u{22ee}")],
      ),
      html.div(
        [
          attribute.id(popover_id),
          attribute.popover(""),
          attribute.class(
            "m-0 mt-0.5 bg-surface-container-low border-2 shadow-lg min-w-28 open:flex flex-col text-center text-sm",
          ),
          attribute.styles([
            #("position-anchor", anchor_name),
            #("position-area", "bottom span-right"),
            #("position-try-fallbacks", "flip-block"),
          ]),
        ],
        [
          html.a(
            [
              attribute.href("/tags/" <> tag_id <> "/name"),
              attribute.class(
                "underline py-2 font-semibold hover:bg-surface-container-high focus-visible:bg-surface-container-highest hover:outline-2 focus-visible:outline-2 outline-on-surface",
              ),
            ],
            [html.text("rename")],
          ),
          html.a(
            [
              attribute.href("/tags/" <> tag_id <> "/confirm-delete"),
              attribute.class(
                "text-error underline py-2 font-semibold hover:bg-error-container/20 focus-visible:bg-error-container/20 hover:outline-2 focus-visible:outline-2 outline-on-surface",
              ),
            ],
            [html.text("remove")],
          ),
        ],
      ),
    ],
  )
}

pub fn delete_account_row(error: option.Option(String)) -> Element(a) {
  html.div(
    [
      attribute.class(
        "grid grid-cols-1 lg:grid-cols-[1fr_auto] gap-3 py-7 border-b-2 border-dotted border-outline/50 items-center",
      ),
    ],
    [
      html.div([attribute.class("space-y-1")], [
        html.p([attribute.class("text-outline text-sm")], [
          html.text("remove account"),
        ]),
        html.p([attribute.class("text-balance")], [
          html.text("remove your account from all of our servers."),
        ]),
      ]),
      ui.button(
        ui.ButtonDestroy,
        [
          attribute.type_("button"),
          attribute.class("w-auto justify-self-end"),
          attribute.attribute("hx-post", "/delete-account"),
          attribute.attribute("hx-disable", "this"),
          attribute.attribute("hx-indicator", "this"),
          attribute.attribute("hx-target", "closest div"),
          attribute.attribute("hx-swap", "outerHTML"),
        ],
        [html.text("delete account"), ui.spinner()],
      ),
      case error {
        option.Some(message) ->
          ui.alert(ui.AlertError, [attribute.class("lg:col-span-2")], [
            ui.alert_title(html.text("Could not start account deletion")),
            ui.alert_description([], html.text(message)),
          ])
        option.None -> element.none()
      },
    ],
  )
}

pub fn update_password_row(error: option.Option(String)) -> Element(a) {
  html.div(
    [
      attribute.class(
        "grid grid-cols-1 lg:grid-cols-[1fr_auto] gap-3 py-7 border-b-2 border-dotted border-outline/50 items-center",
      ),
    ],
    [
      html.dl([attribute.class("space-y-1")], [
        html.dt([attribute.class("text-outline text-sm")], [
          html.text("password"),
        ]),
        html.dd([], [html.text("***********")]),
      ]),
      ui.button(
        ui.ButtonPrimary,
        [
          attribute.type_("button"),
          attribute.class("w-auto justify-self-end"),
          attribute.attribute("hx-post", "/update-password"),
          attribute.attribute("hx-disable", "this"),
          attribute.attribute("hx-indicator", "this"),
          attribute.attribute("hx-target", "closest div"),
          attribute.attribute("hx-swap", "outerHTML"),
        ],
        [html.text("update"), ui.spinner()],
      ),
      case error {
        option.Some(message) ->
          ui.alert(ui.AlertError, [attribute.class("lg:col-span-2")], [
            ui.alert_title(html.text("Could not start password update")),
            ui.alert_description([], html.text(message)),
          ])
        option.None -> element.none()
      },
    ],
  )
}

pub fn edit_name_page(form: Form(Name)) -> Element(a) {
  let name = string.trim(form.field_value(form, "name"))
  let initials = case string.length(name) {
    0 -> "??"
    _ -> string.uppercase(string.slice(from: name, at_index: 0, length: 2))
  }

  layout.document([
    ui.nav_bar("/account"),
    html.main(
      [
        attribute.class(
          "flex flex-col py-10 px-5 lg:px-10 gap-20 max-w-3xl mx-auto my-10 lg:my-20",
        ),
      ],
      [
        html.div([attribute.class("flex flex-col items-center gap-2 mb-4")], [
          html.span(
            [
              attribute.id("edit-name-avatar"),
              attribute.class(
                "uppercase size-16 text-xl bg-on-surface text-surface flex items-center justify-center font-semibold",
              ),
              attribute.aria_hidden(True),
            ],
            [html.text(initials)],
          ),
          html.span(
            [attribute.class("text-outline text-xs uppercase tracking-widest")],
            [html.text("preview")],
          ),
        ]),
        edit_name_form(form),
      ],
    ),
  ])
}

pub fn edit_name_form(form: Form(Name)) -> Element(a) {
  let name_error = list.first(form.field_error_messages(form, "name"))
  let root_error = list.first(form.field_error_messages(form, "root"))

  html.form(
    [
      attribute.action("/account/name"),
      attribute.method("post"),
      attribute.attribute("hx-patch", "/account/name"),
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
            html.text("display name"),
          ]),
          ui.input([
            attribute.type_("text"),
            attribute.name("name"),
            attribute.value(form.field_value(form, "name")),
            attribute.autocomplete("name"),
            attribute.required(True),
            attribute.maxlength(99),
            attribute.aria_invalid(
              string.lowercase(bool.to_string(result.is_ok(name_error))),
            ),
            attribute.attribute(
              "oninput",
              "var v = this.value.trim(); var a = document.getElementById('edit-name-avatar'); if (a) a.textContent = v.length ? Array.from(v).slice(0, 2).join('').toUpperCase() : '??';",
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
      ),
      case root_error {
        Ok(message) ->
          ui.alert(ui.AlertError, [], [
            ui.alert_title(html.text("Could not save your name")),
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
