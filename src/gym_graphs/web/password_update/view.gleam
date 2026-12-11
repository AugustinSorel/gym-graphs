import formal/form.{type Form}
import gleam/bool
import gleam/list
import gleam/result
import gleam/string
import gym_graphs/identity/email.{type Email}
import gym_graphs/web/layout
import gym_graphs/web/password_update/form.{
  type SetPasswordForm, type VerifyPasswordForm,
} as _
import gym_graphs/web/ui
import lustre/attribute
import lustre/element.{type Element}
import lustre/element/html

type CurrentStep {
  VerifyPassword
  SetNewPassword
}

pub fn verify_password_page(children: Element(a)) -> Element(a) {
  password_update_layout(VerifyPassword, "Update your password", children)
}

pub fn set_password_page(children: Element(a)) -> Element(a) {
  password_update_layout(SetNewPassword, "Set your new password", children)
}

fn password_update_layout(
  step: CurrentStep,
  heading: String,
  children: Element(a),
) -> Element(a) {
  let #(number, title) = case step {
    VerifyPassword -> #("01", "verify your password")
    SetNewPassword -> #("02", "set new password")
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
              SetNewPassword -> element.none()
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
                      [html.text("02\tset new password")],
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
          html.text(heading),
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
  password_form(form, email_address, VerifyPassword)
}

pub fn set_password_form(
  form: Form(SetPasswordForm),
  email_address: Email,
) -> Element(a) {
  password_form(form, email_address, SetNewPassword)
}

fn password_form(
  form: Form(data),
  email_address: Email,
  step: CurrentStep,
) -> Element(a) {
  let #(path, label, autocomplete, submit_text, error_title) = case step {
    VerifyPassword -> #(
      "/update-password/verify-password",
      "current password:",
      "current-password",
      "continue",
      "Could not verify your password",
    )
    SetNewPassword -> #(
      "/update-password/set-new-password",
      "new password:",
      "new-password",
      "update password",
      "Could not update your password",
    )
  }
  let password_error = list.first(form.field_error_messages(form, "password"))
  let root_error = list.first(form.field_error_messages(form, "root"))

  html.form(
    [
      attribute.method("post"),
      attribute.action(path),
      attribute.attribute("hx-post", path),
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
          html.text(label),
          ui.input([
            attribute.type_("password"),
            attribute.name("password"),
            attribute.placeholder("********"),
            attribute.autocomplete(autocomplete),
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
            ui.alert_title(html.text(error_title)),
            ui.alert_description([], html.text(message)),
          ])
        Error(_) -> element.none()
      },
      ui.button(ui.ButtonPrimary, [attribute.type_("submit")], [
        html.text(submit_text),
        ui.spinner(),
      ]),
      ui.button(
        ui.ButtonLink,
        [
          attribute.type_("button"),
          attribute.class("ml-auto"),
          attribute.attribute("hx-post", "/update-password/cancel"),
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
      ),
    ],
  )
}
