import formal/form.{type Form}
import gleam/bool
import gleam/list
import gleam/result
import gleam/string
import gym_graphs/identity/email.{type Email}
import gym_graphs/web/account_deletion/form.{
  type ConfirmForm, type VerifyPasswordForm,
} as _
import gym_graphs/web/layout
import gym_graphs/web/ui
import lustre/attribute
import lustre/element.{type Element}
import lustre/element/html

type CurrentStep {
  VerifyPassword
  Confirm
}

pub fn verify_password_page(children: Element(a)) -> Element(a) {
  account_deletion_layout(VerifyPassword, children)
}

pub fn confirm_page(children: Element(a)) -> Element(a) {
  account_deletion_layout(Confirm, children)
}

fn account_deletion_layout(
  step: CurrentStep,
  children: Element(a),
) -> Element(a) {
  let #(number, title) = case step {
    VerifyPassword -> #("01", "verify your password")
    Confirm -> #("02", "confirm deletion")
  }

  layout.document([
    html.main([attribute.class("grid lg:grid-cols-[1fr_auto_1fr] min-h-dvh")], [
      html.section(
        [
          attribute.class(
            "bg-surface-container-high hidden lg:grid p-20 gap-20 grid-rows-[auto_1fr] justify-content-center",
          ),
        ],
        [
          html.header([], [
            html.span([attribute.class("text-sm uppercase")], [
              html.text("gym graphs"),
            ]),
          ]),
          html.div([attribute.class("grid grid-rows-[1fr_auto_1fr]")], [
            html.div([attribute.class("row-start-2 flex flex-col")], [
              html.span(
                [attribute.class("text-[15rem] font-bold leading-[0.85]")],
                [html.text(number)],
              ),
              html.span([attribute.class("text-3xl font-bold uppercase")], [
                html.text(title),
              ]),
            ]),
            case step {
              Confirm -> element.none()
              VerifyPassword ->
                html.ol(
                  [
                    attribute.class(
                      "row-start-3 flex flex-col justify-end text-outline gap-1",
                    ),
                  ],
                  [
                    html.li(
                      [
                        attribute.class(
                          "flex items-center whitespace-pre before:bg-current before:left-0 before:w-8 before:mr-3 before:h-px before:inline-block uppercase text-sm",
                        ),
                      ],
                      [html.text("02\tconfirm deletion")],
                    ),
                  ],
                )
            },
          ]),
        ],
      ),
      html.hr([attribute.class("bg-current w-1 h-full hidden lg:block")]),
      html.section([attribute.class("max-w-xl w-full m-auto space-y-15 p-4")], [
        html.h1([attribute.class("text-xl lg:text-5xl text-center")], [
          html.text("Delete your account"),
        ]),
        children,
      ]),
    ]),
  ])
}

pub fn verify_password_form(
  form: Form(VerifyPasswordForm),
  email_address: Email,
) -> Element(a) {
  let password_error = list.first(form.field_error_messages(form, "password"))
  let root_error = list.first(form.field_error_messages(form, "root"))

  html.form(
    [
      attribute.method("post"),
      attribute.action("/delete-account/verify-password"),
      attribute.attribute("hx-post", "/delete-account/verify-password"),
      attribute.attribute("hx-disable", "find button[type='submit']"),
      attribute.attribute("hx-indicator", "find button[type='submit']"),
      attribute.attribute("hx-swap", "outerHTML"),
      attribute.class("flex flex-col py-10 px-5 lg:px-10 gap-10"),
    ],
    [
      html.input([
        attribute.type_("hidden"),
        attribute.name("email"),
        attribute.autocomplete("email"),
        attribute.value(email.to_string(email_address)),
      ]),
      html.label(
        [attribute.class("grid gap-1 has-[>[aria-invalid=true]]:text-error")],
        [
          html.text("current password:"),
          ui.input([
            attribute.type_("password"),
            attribute.name("password"),
            attribute.placeholder("********"),
            attribute.autocomplete("current-password"),
            attribute.required(True),
            attribute.aria_invalid(
              string.lowercase(bool.to_string(result.is_ok(password_error))),
            ),
          ]),
          case password_error {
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
            ui.alert_title(html.text("Could not verify your password")),
            ui.alert_description([], html.text(message)),
          ])
        Error(_) -> element.none()
      },
      ui.button(ui.ButtonPrimary, [attribute.type_("submit")], [
        html.text("continue"),
        ui.spinner(),
      ]),
      cancel_button(),
    ],
  )
}

pub fn confirm_form(form: Form(ConfirmForm)) -> Element(a) {
  let root_error = list.first(form.field_error_messages(form, "root"))

  html.form(
    [
      attribute.method("post"),
      attribute.action("/delete-account/confirm"),
      attribute.attribute("hx-post", "/delete-account/confirm"),
      attribute.attribute("hx-disable", "find button[type='submit']"),
      attribute.attribute("hx-indicator", "find button[type='submit']"),
      attribute.attribute("hx-swap", "outerHTML"),
      attribute.class("flex flex-col py-10 px-5 lg:px-10 gap-10"),
    ],
    [
      html.p([attribute.class("text-center")], [
        html.text(
          "Are you sure you want to permanently delete your account? This action cannot be undone.",
        ),
      ]),
      ui.button(ui.ButtonDestroy, [attribute.type_("submit")], [
        html.text("yes, delete my account"),
        ui.spinner(),
      ]),
      case root_error {
        Ok(message) ->
          ui.alert(ui.AlertError, [], [
            ui.alert_title(html.text("Could not delete your account")),
            ui.alert_description([], html.text(message)),
          ])
        Error(_) -> element.none()
      },
      cancel_button(),
    ],
  )
}

fn cancel_button() -> Element(a) {
  ui.button(
    ui.ButtonLink,
    [
      attribute.type_("button"),
      attribute.class("ml-auto"),
      attribute.attribute("hx-post", "/delete-account/cancel"),
      attribute.attribute(
        "hx-on::config:request",
        "ctx.request.body = new FormData()",
      ),
      attribute.attribute("hx-disable", "this"),
      attribute.attribute("hx-indicator", "this"),
      attribute.attribute("hx-target", "closest form"),
      attribute.attribute("hx-swap", "outerHTML"),
    ],
    [html.text("cancel"), ui.spinner()],
  )
}
