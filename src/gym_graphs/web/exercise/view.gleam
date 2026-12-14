import gleam/int
import gleam/list
import gym_graphs/id
import gym_graphs/web/layout
import gym_graphs/web/ui
import gym_graphs/workout/tag.{type Tag}
import lustre/attribute
import lustre/element.{type Element}
import lustre/element/html

pub fn page(exercise_count: Int, tags: List(Tag)) -> Element(a) {
  layout.document([
    ui.nav_bar("/exercises"),
    html.main(
      [
        attribute.class(
          "flex flex-col py-10 px-5 lg:px-10 gap-10 lg:gap-20 max-w-3xl mx-auto my-10 lg:my-20",
        ),
      ],
      [
        html.header([attribute.class("grid grid-cols-[1fr_auto] gap-4")], [
          html.h1([attribute.class("text-outline uppercase text-sm")], [
            html.text("exercises (" <> int.to_string(exercise_count) <> ")"),
          ]),
          ui.button(
            ui.ButtonLink,
            [
              attribute.type_("button"),
              attribute.disabled(True),
              attribute.title(
                "Adding exercises is not available in this preview",
              ),
            ],
            [html.text("+ add")],
          ),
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
                    html.legend([attribute.class("sr-only")], [
                      html.text("tags"),
                    ]),
                    html.div(
                      [attribute.class("flex flex-wrap gap-2")],
                      list.map(tags, fn(tag) {
                        html.label(
                          [
                            attribute.class(
                              "border-2 border-on-surface px-3 py-1 text-sm cursor-pointer has-[:checked]:bg-on-surface has-[:checked]:text-surface hover:bg-on-surface/10 transition-colors has-[:focus-visible]:ring-4 ring-on-surface ring-offset-2 ring-offset-surface",
                            ),
                          ],
                          [
                            html.input([
                              attribute.type_("checkbox"),
                              attribute.name("filter_tag_ids"),
                              attribute.value(int.to_string(id.to_int(tag.id))),
                              attribute.class("sr-only"),
                            ]),
                            html.text(" " <> tag.name),
                          ],
                        )
                      }),
                    ),
                  ],
                ),
              ])
          },
        ]),
      ],
    ),
  ])
}
