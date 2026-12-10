import gleam/string
import gym_graphs/identity/account.{type Profile}
import gym_graphs/identity/email
import gym_graphs/web/layout
import gym_graphs/web/ui
import lustre/attribute
import lustre/element.{type Element}
import lustre/element/html

pub fn page(profile: Profile) -> Element(a) {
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
                  "space-y-1 py-7 border-b-2 border-dotted border-outline/50",
                ),
              ],
              [
                html.dt([attribute.class("text-outline text-sm")], [
                  html.text("name"),
                ]),
                html.dd([attribute.class("capitalize break-all")], [
                  html.text(name),
                ]),
              ],
            ),
          ]),
        ]),
      ],
    ),
  ])
}
