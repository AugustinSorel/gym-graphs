import gym_graphs/web/format
import gym_graphs/web/layout
import gym_graphs/web/ui
import gym_graphs/weight.{type Weight, type WeightUnit}
import lustre/attribute
import lustre/element.{type Element}
import lustre/element/html

pub type Summary {
  Summary(
    total_volume: Weight,
    total_sets: Int,
    total_weight: Weight,
    exercises_count: Int,
  )
}

pub fn page(summary: Summary, unit: WeightUnit) -> Element(a) {
  layout.document([
    ui.nav_bar("/stats"),
    html.main(
      [
        attribute.class(
          "flex flex-col py-10 px-5 lg:px-10 gap-16 max-w-3xl mx-auto my-10 lg:my-20",
        ),
      ],
      [
        html.header([attribute.class("space-y-3")], [
          html.h1([attribute.class("uppercase font-semibold text-3xl")], [
            html.text("Your stats"),
          ]),
        ]),
        html.section([attribute.attribute("aria-labelledby", "stats-period")], [
          html.h2(
            [
              attribute.id("stats-period"),
              attribute.class(
                "border-b-4 border-on-surface pb-2 uppercase text-outline text-sm",
              ),
            ],
            [html.text("Last 30 days")],
          ),
          html.dl(
            [
              attribute.class(
                "grid grid-cols-2 py-7 text-center relative after:absolute after:border-l-2 after:border-dotted after:border-outline/50 after:top-7 after:bottom-7 after:left-1/2 before:absolute before:border-t-2 before:border-dotted before:border-outline/50 before:left-0 before:right-0 before:top-1/2 before:-translate-x-px after:translate-y-px",
              ),
            ],
            [
              metric(
                "total volume",
                ui.display_weight(summary.total_volume, unit),
              ),
              metric(
                "total sets",
                html.text(format.integer(summary.total_sets)),
              ),
              metric(
                "total weight",
                ui.display_weight(summary.total_weight, unit),
              ),
              metric(
                "exercises",
                html.text(format.integer(summary.exercises_count)),
              ),
            ],
          ),
        ]),
      ],
    ),
  ])
}

fn metric(label: String, value: Element(a)) -> Element(a) {
  html.div([attribute.class("py-6 px-2 space-y-2")], [
    html.dt([attribute.class("text-outline text-xs")], [html.text(label)]),
    html.dd(
      [attribute.class("text-xl sm:text-2xl font-semibold tabular-nums")],
      [value],
    ),
  ])
}
