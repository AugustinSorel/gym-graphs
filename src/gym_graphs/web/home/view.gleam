import gym_graphs/web/layout
import lustre/attribute
import lustre/element.{type Element}
import lustre/element/html

// Explicit UTC dates are required by the shared exercise graph renderer.
const graph_data = "[
  {\"date\":\"2025-01-01T00:00:00Z\",\"oneRepMax\":72.3},
  {\"date\":\"2025-01-08T00:00:00Z\",\"oneRepMax\":74.1},
  {\"date\":\"2025-01-15T00:00:00Z\",\"oneRepMax\":73.8},
  {\"date\":\"2025-01-22T00:00:00Z\",\"oneRepMax\":76.5},
  {\"date\":\"2025-01-29T00:00:00Z\",\"oneRepMax\":75.2},
  {\"date\":\"2025-02-05T00:00:00Z\",\"oneRepMax\":78.9},
  {\"date\":\"2025-02-12T00:00:00Z\",\"oneRepMax\":79.4},
  {\"date\":\"2025-02-19T00:00:00Z\",\"oneRepMax\":80.1},
  {\"date\":\"2025-02-26T00:00:00Z\",\"oneRepMax\":78.6},
  {\"date\":\"2025-03-05T00:00:00Z\",\"oneRepMax\":82.3},
  {\"date\":\"2025-03-12T00:00:00Z\",\"oneRepMax\":83.7},
  {\"date\":\"2025-03-19T00:00:00Z\",\"oneRepMax\":81.9},
  {\"date\":\"2025-03-26T00:00:00Z\",\"oneRepMax\":86.2},
  {\"date\":\"2025-04-02T00:00:00Z\",\"oneRepMax\":85.0},
  {\"date\":\"2025-04-09T00:00:00Z\",\"oneRepMax\":88.4},
  {\"date\":\"2025-04-16T00:00:00Z\",\"oneRepMax\":87.1},
  {\"date\":\"2025-04-23T00:00:00Z\",\"oneRepMax\":90.5}
]"

pub fn page() -> Element(a) {
  layout.document([
    html.main(
      [
        attribute.class(
          "max-w-app mx-auto p-4 lg:p-20 space-y-32 lg:space-y-48",
        ),
      ],
      [header(), hero(), progress(), features(), call_to_action()],
    ),
  ])
}

fn header() -> Element(a) {
  html.header([attribute.class("flex items-center justify-between")], [
    html.span([attribute.class("text-sm uppercase")], [html.text("gym graphs")]),
    html.a(
      [
        attribute.href("https://github.com/augustinsorel/gym-graphs"),
        attribute.target("_blank"),
        attribute.rel("noopener noreferrer"),
        attribute.class(
          "text-sm text-outline hover:text-on-surface transition-colors outline-none focus-visible:ring-3 focus-visible:ring-offset-4 focus-visible:ring-offset-surface",
        ),
      ],
      [html.text("github")],
    ),
  ])
}

fn hero() -> Element(a) {
  html.section([attribute.class("flex flex-col justify-center gap-8")], [
    html.h1([attribute.class("text-3xl lg:text-6xl uppercase leading-tight")], [
      html.text("Your strength,"),
      html.br([]),
      html.text("as a graph."),
    ]),
    html.p(
      [
        attribute.class(
          "text-sm text-outline leading-relaxed text-balance max-w-3xl",
        ),
      ],
      [
        html.text(
          "log your sessions. watch each exercise trend upward. gym graphs turns your training log into the clearest progress report you've ever seen.",
        ),
      ],
    ),
    actions(False),
  ])
}

fn actions(inverted: Bool) -> Element(a) {
  let primary_classes = case inverted {
    True ->
      "bg-surface text-on-surface hover:bg-surface/80 focus-visible:ring-surface focus-visible:ring-offset-on-surface"
    False ->
      "bg-on-surface text-surface hover:bg-on-surface/80 focus-visible:ring-on-surface focus-visible:ring-offset-surface"
  }
  let link_classes = case inverted {
    True -> "focus-visible:ring-surface focus-visible:ring-offset-on-surface"
    False -> "focus-visible:ring-on-surface focus-visible:ring-offset-surface"
  }
  html.nav([attribute.class("flex flex-wrap gap-6 items-center")], [
    html.a(
      [
        attribute.href("/sign-up"),
        attribute.class(
          "inline-flex h-9 items-center justify-center px-4 py-2 text-sm font-semibold whitespace-nowrap transition-colors outline-none focus-visible:ring-4 focus-visible:ring-offset-2 "
          <> primary_classes,
        ),
      ],
      [html.text("start tracking")],
    ),
    html.a(
      [
        attribute.href("/sign-in"),
        attribute.class(
          "text-sm font-semibold underline hover:text-current/70 transition-colors outline-none focus-visible:ring-3 focus-visible:ring-offset-4 "
          <> link_classes,
        ),
      ],
      [html.text("sign in")],
    ),
  ])
}

fn progress() -> Element(a) {
  html.section([attribute.class("flex flex-col")], [
    html.h2(
      [
        attribute.class(
          "uppercase text-outline border-b-4 border-on-surface text-sm pb-2 flex justify-between",
        ),
      ],
      [
        html.abbr(
          [
            attribute.title("one repetition maximum"),
            attribute.class("no-underline"),
          ],
          [html.text("1 rep max")],
        ),
        html.span([], [html.text("deadlift")]),
      ],
    ),
    html.script(
      [attribute.id("exercise-graph-data"), attribute.type_("application/json")],
      graph_data,
    ),
    html.div(
      [
        attribute.id("exercise-graph"),
        attribute.attribute("data-unit", "kg"),
        attribute.class(
          "w-full h-72 border-b-2 border-dotted border-outline/50",
        ),
      ],
      [],
    ),
    html.dl(
      [
        attribute.class(
          "py-7 border-b-2 border-dotted border-outline/50 grid grid-cols-2 lg:grid-cols-4 gap-y-6 text-center",
        ),
      ],
      [
        fact("best 1rm", "90.5", "kg", True),
        fact("best set", "85.0", "kg * 2", True),
        fact("avg reps / set", "4.8", "", True),
        fact("sessions", "17", "", False),
      ],
    ),
  ])
}

fn fact(
  label: String,
  value: String,
  suffix: String,
  has_border: Bool,
) -> Element(a) {
  let classes = case has_border {
    True -> "grid gap-1 lg:border-r-2 border-dotted border-outline/50"
    False -> "grid gap-1"
  }
  html.div([attribute.class(classes)], [
    html.dt([attribute.class("text-outline text-xs")], [html.text(label)]),
    html.dd([attribute.class("text-xl font-semibold")], [
      html.text(value),
      case suffix {
        "" -> element.none()
        suffix ->
          html.span([attribute.class("text-sm font-normal text-outline")], [
            html.text(" " <> suffix),
          ])
      },
    ]),
  ])
}

fn features() -> Element(a) {
  html.section([attribute.class("flex flex-col")], [
    html.h2(
      [
        attribute.class(
          "uppercase text-outline border-b-4 border-on-surface text-sm pb-2",
        ),
      ],
      [html.text("what you get")],
    ),
    html.ul([attribute.class("flex flex-col")], [
      feature(
        "one rep max",
        "01",
        "Thirteen 1RM formulas. Pick Epley, Brzycki or whatever you argue about.",
      ),
      feature(
        "tags",
        "02",
        "Group exercises by muscle. Filter your training log by tag.",
      ),
      feature(
        "your progress",
        "03",
        "See your best sets, daily strength trends and training stats.",
      ),
      feature(
        "speed",
        "04",
        "Log several sets together. Spend less time typing between lifts.",
      ),
    ]),
  ])
}

fn feature(label: String, number: String, description: String) -> Element(a) {
  html.li(
    [
      attribute.class(
        "grid grid-cols-[1fr_auto] py-6 border-b-2 border-dotted border-outline/50",
      ),
    ],
    [
      html.p([attribute.class("text-outline text-xs")], [html.text(label)]),
      html.span(
        [attribute.class("text-outline text-xs tabular-nums shrink-0")],
        [html.text(number)],
      ),
      html.p([attribute.class("text-sm mt-1")], [html.text(description)]),
    ],
  )
}

fn call_to_action() -> Element(a) {
  html.section(
    [
      attribute.class(
        "outline outline-5 outline-surface outline-offset-[-12px] border-2 bg-on-surface text-surface p-9 flex flex-col gap-6 border-on-surface",
      ),
    ],
    [
      html.div([], [
        html.h2([attribute.class("text-2xl font-bold")], [
          html.text("Free while you lift."),
        ]),
        html.p([attribute.class("text-sm text-outline leading-relaxed mt-3")], [
          html.text(
            "Unlimited exercises, unlimited sets, unlimited graphs. No card.",
          ),
        ]),
      ]),
      actions(True),
    ],
  )
}
