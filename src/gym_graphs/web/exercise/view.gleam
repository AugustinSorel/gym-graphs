import formal/form.{type Form}
import gleam/bool
import gleam/float
import gleam/int
import gleam/json
import gleam/list
import gleam/option
import gleam/order
import gleam/result
import gleam/string
import gleam/time/duration
import gleam/time/timestamp
import gleam/uri
import gym_graphs/id
import gym_graphs/identity/account.{type OneRepMaxAlgorithm}
import gym_graphs/web/exercise/form.{type CreateExercise} as _
import gym_graphs/web/format
import gym_graphs/web/layout
import gym_graphs/web/ui
import gym_graphs/weight.{type WeightUnit}
import gym_graphs/workout/exercise.{type Page}
import gym_graphs/workout/one_rep_max
import gym_graphs/workout/tag.{type Tag}
import gym_graphs/workout/workout_set
import lustre/attribute
import lustre/element.{type Element}
import lustre/element/html

pub fn page(
  exercise_count: Int,
  tags: List(Tag),
  exercises: Page,
  weight_unit: WeightUnit,
  algorithm: OneRepMaxAlgorithm,
) -> Element(a) {
  let selected_count =
    tags
    |> list.filter(fn(tag) {
      list.contains(exercises.filter_tag_ids, id.to_int(tag.id))
    })
    |> list.length()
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
              [
                html.text("filters"),
                html.output(
                  [
                    attribute.id("filter-count"),
                    attribute.class(
                      "[&:not(:empty)]:before:content-['_('] [&:not(:empty)]:after:content-[')']",
                    ),
                  ],
                  [
                    html.text(case selected_count {
                      0 -> ""
                      count -> int.to_string(count)
                    }),
                  ],
                ),
              ],
            ),
            html.form(
              [
                attribute.id("exercises-filter-form"),
                attribute.action("/exercises"),
                attribute.method("get"),
                attribute.attribute("hx-get", "/exercises"),
                attribute.attribute("hx-trigger", "change"),
                attribute.attribute("hx-target", "#exercises-table"),
                attribute.attribute("hx-swap", "outerHTML"),
                attribute.attribute("hx-push-url", "true"),
                attribute.attribute("hx-sync", "#exercises-page:replace"),
                attribute.attribute(
                  "hx-on:change",
                  "var count = this.querySelectorAll('input:checked').length; document.getElementById('filter-count').textContent = count > 0 ? String(count) : '';",
                ),
              ],
              [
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
                        tag_option(
                          tag,
                          "filter_tag_ids",
                          list.contains(
                            exercises.filter_tag_ids,
                            id.to_int(tag.id),
                          ),
                        )
                      }),
                    ),
                  ],
                ),
              ],
            ),
          ])
      },
    ]),
    table(exercises, weight_unit, algorithm),
  ])
}

pub fn table(
  exercises: Page,
  weight_unit: WeightUnit,
  algorithm: OneRepMaxAlgorithm,
) -> Element(a) {
  use <- bool.guard(
    when: list.is_empty(exercises.rows),
    return: case exercises.filter_tag_ids {
      [_, ..] ->
        html.div(
          [
            attribute.id("exercises-table"),
            attribute.class("py-12 text-center text-outline"),
          ],
          [html.text("no exercises match these filters")],
        )
      [] ->
        html.div(
          [
            attribute.id("exercises-table"),
            attribute.class(
              "border-b-2 border-dotted border-outline/50 py-12 text-center",
            ),
          ],
          [
            html.p([attribute.class("font-semibold")], [
              html.text("no exercises yet"),
            ]),
            html.p([attribute.class("mt-2 text-outline text-sm")], [
              html.text(
                "Add your first exercise to start tracking your workouts.",
              ),
            ]),
            ui.link(
              [
                attribute.href("/exercises/new"),
                attribute.class("mt-5 inline-block"),
              ],
              [html.text("+ add exercise")],
            ),
          ],
        )
    },
  )
  html.table(
    [
      attribute.id("exercises-table"),
      attribute.class("caption-bottom text-sm lg:table-fixed w-full"),
    ],
    [
      html.caption([attribute.class("sr-only")], [html.text("exercises")]),
      html.thead([attribute.class("border-b-2 text-nowrap")], [
        html.tr([], [
          html.th(
            [
              attribute.scope("col"),
              attribute.class(
                "h-10 pl-0 p-4 text-left align-middle font-semibold text-outline uppercase text-xs tracking-wide",
              ),
            ],
            [html.text("name")],
          ),
          html.th(
            [
              attribute.scope("col"),
              attribute.class(
                "h-10 p-4 pr-0 lg:pr-4 align-middle font-semibold text-outline uppercase text-xs tracking-wide text-right lg:text-left w-34",
              ),
            ],
            [
              html.text("last 1"),
              html.abbr(
                [
                  attribute.title("rep maximum"),
                  attribute.class("no-underline"),
                ],
                [html.text("rm")],
              ),
            ],
          ),
          html.th(
            [
              attribute.scope("col"),
              attribute.class(
                "h-10 p-4 text-left align-middle font-semibold text-outline uppercase text-xs tracking-wide lg:table-cell hidden w-18",
              ),
            ],
            [html.text("sets")],
          ),
          html.th(
            [
              attribute.scope("col"),
              attribute.class(
                "h-10 pr-0 p-4 text-left align-middle font-semibold text-outline uppercase text-xs tracking-wide lg:table-cell hidden w-34",
              ),
            ],
            [html.text("last set")],
          ),
        ]),
      ]),
      rows(exercises, weight_unit, algorithm),
    ],
  )
}

pub fn rows(
  exercises: Page,
  weight_unit: WeightUnit,
  algorithm: OneRepMaxAlgorithm,
) -> Element(a) {
  let now = timestamp.system_time()
  element.fragment([
    html.tbody(
      [],
      list.map(exercises.rows, fn(exercise) {
        html.tr(
          [
            attribute.class(
              "bg-[radial-gradient(circle,color-mix(in_srgb,var(--outline)_50%,transparent)_30%,transparent_40%)] bg-bottom bg-[size:4px_2px] bg-repeat-x transition-colors hover:bg-surface-container/50 relative",
            ),
          ],
          [
            html.td(
              [
                attribute.class(
                  "pl-0 p-4 align-middle font-medium lowercase break-words",
                ),
              ],
              [
                html.a(
                  [
                    attribute.href(
                      "/exercises/" <> int.to_string(id.to_int(exercise.id)),
                    ),
                    attribute.class(
                      "before:absolute before:inset-0 before:z-1 font-semibold underline hover:text-current/70 transition-colors outline-none focus-visible:ring-4 focus-visible:ring-offset-2 focus-visible:ring-offset-surface",
                    ),
                  ],
                  [html.text(exercise.name)],
                ),
              ],
            ),
            latest_one_rep_max_cell(exercise, weight_unit, algorithm),
            html.td(
              [
                attribute.class(
                  "p-4 align-middle text-outline lg:table-cell hidden",
                ),
              ],
              [
                html.text(case exercise.set_count {
                  0 -> "-"
                  count -> format.integer(count)
                }),
              ],
            ),
            html.td(
              [
                attribute.class(
                  "pr-0 p-4 align-middle text-outline lg:table-cell hidden whitespace-nowrap",
                ),
              ],
              [
                case exercise.latest_done_at {
                  option.None -> html.text("-")
                  option.Some(done_at) ->
                    html.time(
                      [
                        attribute.datetime(timestamp.to_rfc3339(
                          done_at,
                          duration.seconds(0),
                        )),
                      ],
                      [html.text(format.time_ago(done_at, now))],
                    )
                },
              ],
            ),
          ],
        )
      }),
    ),
    case exercises.next_cursor {
      option.None -> element.none()
      option.Some(cursor) ->
        html.tbody(
          [
            attribute.id("exercises-load-more"),
            attribute.attribute(
              "hx-get",
              "/exercises/rows?cursor="
                <> int.to_string(id.to_int(cursor.id))
                <> "&after_name="
                <> uri.percent_encode(cursor.name)
                <> string.concat(
                list.map(exercises.filter_tag_ids, fn(tag_id) {
                  "&filter_tag_ids="
                  <> uri.percent_encode(int.to_string(tag_id))
                }),
              ),
            ),
            attribute.attribute("hx-trigger", "revealed, click target:button"),
            attribute.attribute("hx-target", "#exercises-load-more"),
            attribute.attribute("hx-swap", "outerHTML"),
            attribute.attribute("hx-include", "none"),
            attribute.attribute("hx-sync", "#exercises-page:abort"),
            attribute.attribute("hx-disable", "find button"),
            attribute.aria_label("Loading more exercises"),
          ],
          [
            html.tr([attribute.class("[.htmx-request_&]:hidden")], [
              html.td(
                [attribute.colspan(4), attribute.class("py-3 text-center")],
                [
                  ui.button(
                    ui.ButtonLink,
                    [
                      attribute.type_("button"),
                      attribute.class("text-outline font-normal no-underline"),
                    ],
                    [html.text("load more")],
                  ),
                ],
              ),
            ]),
            ..list.repeat(
              html.tr([attribute.class("hidden [.htmx-request_&]:table-row")], [
                html.td(
                  [
                    attribute.colspan(4),
                    attribute.aria_hidden(True),
                    attribute.class(
                      "animate-pulse motion-reduce:animate-none h-13 bg-[radial-gradient(circle,color-mix(in_srgb,var(--outline)_50%,transparent)_30%,transparent_40%)] bg-bottom bg-[size:4px_2px] bg-repeat-x",
                    ),
                  ],
                  [],
                ),
              ]),
              times: 3,
            )
          ],
        )
    },
  ])
}

fn latest_one_rep_max_cell(
  exercise: exercise.Summary,
  unit: WeightUnit,
  algorithm: OneRepMaxAlgorithm,
) -> Element(a) {
  let attributes = [
    attribute.class(
      "p-4 pr-0 lg:pr-4 align-middle text-outline text-right lg:text-left whitespace-nowrap",
    ),
  ]
  html.td(attributes, [
    case exercise.latest_set {
      option.None -> html.text("-")
      option.Some(latest_set) -> {
        let latest =
          one_rep_max.calculate(
            weight.in_grams(latest_set.weight),
            latest_set.repetitions,
            algorithm,
          )
        case latest {
          Error(_) -> html.text("-")
          Ok(latest) ->
            element.fragment([
              ui.display_weight(weight.from_grams(float.round(latest)), unit),
              case exercise.previous_set {
                option.None -> element.none()
                option.Some(previous_set) -> {
                  let previous =
                    one_rep_max.calculate(
                      weight.in_grams(previous_set.weight),
                      previous_set.repetitions,
                      algorithm,
                    )
                  case previous {
                    Error(_) -> element.none()
                    Ok(previous) -> {
                      let #(label, symbol) = case
                        float.compare(latest, previous)
                      {
                        order.Gt -> #("up", " \u{2191}")
                        order.Lt -> #("down", " \u{2193}")
                        order.Eq -> #("unchanged", " -")
                      }
                      html.span([attribute.aria_label(label)], [
                        html.text(symbol),
                      ])
                    }
                  }
                }
              },
            ])
        }
      }
    },
  ])
}

pub fn rows_error(message: String) -> Element(a) {
  html.tbody([], [
    html.tr([], [
      html.td(
        [attribute.colspan(4), attribute.class("py-4 text-center space-y-2")],
        [
          html.p([attribute.role("alert"), attribute.class("text-error")], [
            html.text(message),
          ]),
          ui.link([attribute.href("/exercises")], [
            html.text("Reload exercises"),
          ]),
        ],
      ),
    ]),
  ])
}

pub fn detail_page(
  details: exercise.Details,
  facts: exercise.Facts,
  graph: List(exercise.GraphPoint),
  tags: List(Tag),
  selected_tag_ids: List(id.Id(Tag)),
  unit: WeightUnit,
  sets: workout_set.Page,
  algorithm: OneRepMaxAlgorithm,
) -> Element(a) {
  page_layout([
    html.header(
      [attribute.class("grid grid-cols-[1fr_auto] gap-y-10 lg:gap-y-5")],
      [
        html.h1(
          [
            attribute.class(
              "text-3xl font-semibold capitalize col-span-2 break-words",
            ),
          ],
          [html.text(details.exercise.name)],
        ),
        html.span([attribute.class("uppercase text-outline text-sm")], [
          html.text("sets (" <> int.to_string(details.set_count) <> ")"),
        ]),
        ui.link(
          [
            attribute.href(
              "/exercises/"
              <> int.to_string(id.to_int(details.exercise.id))
              <> "/sets/new",
            ),
            attribute.aria_label("Add sets"),
          ],
          [html.text("+ add")],
        ),
      ],
    ),
    exercise_facts(facts, unit),
    exercise_graph(graph, unit),
    exercise_sets(details.exercise.id, sets, details.set_count, unit, algorithm),
    exercise_tags(details.exercise.id, tags, selected_tag_ids),
    exercise_manage(details.exercise),
  ])
}

pub fn exercise_sets(
  exercise_id: id.Id(exercise.Exercise),
  sets: workout_set.Page,
  total_count: Int,
  unit: WeightUnit,
  algorithm: OneRepMaxAlgorithm,
) -> Element(a) {
  html.section(
    [attribute.attribute("aria-labelledby", "exercise-sets-heading")],
    [
      html.h2(
        [
          attribute.id("exercise-sets-heading"),
          attribute.class(
            "uppercase text-outline border-b-4 border-on-surface text-sm pb-2 w-full",
          ),
        ],
        [html.text("sets")],
      ),
      case sets.rows {
        [] ->
          html.p(
            [
              attribute.class(
                "py-12 border-b-2 border-dotted border-outline/50 text-center text-outline",
              ),
            ],
            [html.text("no sets yet")],
          )
        _ ->
          html.ol(
            [
              attribute.id("sets-list"),
              attribute.class("list-none"),
              attribute.attribute(
                "style",
                "counter-reset: set-list " <> int.to_string(total_count + 1),
              ),
            ],
            [exercise_set_rows(exercise_id, sets, unit, algorithm)],
          )
      },
    ],
  )
}

pub fn exercise_set_rows(
  exercise_id: id.Id(exercise.Exercise),
  sets: workout_set.Page,
  unit: WeightUnit,
  algorithm: OneRepMaxAlgorithm,
) -> Element(a) {
  element.fragment([
    element.fragment(
      list.map(sets.rows, fn(set) {
        let set_id = int.to_string(id.to_int(set.id))
        let popover_id = "set-menu-" <> set_id
        let anchor_name = "--set-anchor-" <> set_id
        let estimate =
          one_rep_max.calculate(
            weight.in_grams(set.weight),
            set.repetitions,
            algorithm,
          )
        html.li(
          [
            attribute.id("set-" <> int.to_string(id.to_int(set.id))),
            attribute.class(
              "border-b-2 border-dotted border-outline/50 py-3 [counter-increment:set-list_-1] grid grid-cols-[auto_1fr_auto] items-center gap-x-3 before:content-[counter(set-list)_'.'] before:text-outline before:text-sm",
            ),
          ],
          [
            html.dl(
              [
                attribute.class(
                  "grid grid-cols-3 gap-x-2 sm:gap-x-6 gap-y-1 text-sm min-w-0",
                ),
              ],
              [
                set_metric(
                  html.abbr(
                    [
                      attribute.title("one repetition maximum"),
                      attribute.class("no-underline"),
                    ],
                    [html.text("1rm")],
                  ),
                  case estimate {
                    Ok(value) ->
                      ui.display_weight(
                        weight.from_grams(float.round(value)),
                        unit,
                      )
                    Error(_) -> html.text("-")
                  },
                ),
                set_metric(
                  html.text("weight"),
                  ui.display_weight(set.weight, unit),
                ),
                set_metric(
                  html.abbr(
                    [
                      attribute.title("repetitions"),
                      attribute.class("no-underline"),
                    ],
                    [html.text("reps")],
                  ),
                  html.text(int.to_string(set.repetitions)),
                ),
              ],
            ),
            ui.button(
              ui.ButtonGhost,
              [
                attribute.type_("button"),
                attribute.class("size-10 text-outline"),
                attribute.popovertarget(popover_id),
                attribute.aria_label("Set options"),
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
                    attribute.href(
                      "/exercises/"
                      <> int.to_string(id.to_int(exercise_id))
                      <> "/sets/"
                      <> set_id
                      <> "/edit",
                    ),
                    attribute.class(
                      "underline py-2 font-semibold hover:bg-surface-container-high focus-visible:bg-surface-container-highest hover:outline-2 focus-visible:outline-2 outline-on-surface",
                    ),
                  ],
                  [html.text("edit")],
                ),
                html.a(
                  [
                    attribute.href(
                      "/exercises/"
                      <> int.to_string(id.to_int(exercise_id))
                      <> "/sets/"
                      <> set_id
                      <> "/confirm-delete",
                    ),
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
      }),
    ),
    case sets.next_cursor {
      option.None -> element.none()
      option.Some(cursor) -> sets_load_more(exercise_id, cursor, option.None)
    },
  ])
}

fn set_metric(label: Element(a), value: Element(a)) -> Element(a) {
  html.div([attribute.class("min-w-0 break-words")], [
    html.dt([attribute.class("text-outline text-xs")], [label]),
    html.dd([], [value]),
  ])
}

fn sets_load_more(
  exercise_id: id.Id(exercise.Exercise),
  cursor: workout_set.Cursor,
  error: option.Option(String),
) -> Element(a) {
  html.li(
    [
      attribute.id("sets-load-more"),
      attribute.class("list-none"),
      attribute.attribute(
        "hx-get",
        "/exercises/"
          <> int.to_string(id.to_int(exercise_id))
          <> "/sets?cursor="
          <> uri.percent_encode(timestamp.to_rfc3339(
          cursor.done_at,
          duration.seconds(0),
        ))
          <> "&cursor_id="
          <> int.to_string(id.to_int(cursor.id)),
      ),
      attribute.attribute("hx-trigger", "click target:button"),
      attribute.attribute("hx-target", "this"),
      attribute.attribute("hx-swap", "outerHTML"),
      attribute.attribute("hx-include", "none"),
      attribute.attribute("hx-disable", "find button"),
      attribute.attribute("hx-sync", "this:drop"),
      attribute.attribute(
        "hx-on::before:request",
        "this.querySelector('[role=alert]').hidden = true",
      ),
      attribute.attribute(
        "hx-on::error",
        "this.querySelector('[role=alert]').hidden = false",
      ),
    ],
    [
      html.p(
        [
          attribute.role("alert"),
          attribute.hidden(error == option.None),
          attribute.class("text-error text-sm pt-3 text-center"),
        ],
        [
          html.text(option.unwrap(
            error,
            "Could not load sets. Please try again.",
          )),
        ],
      ),
      html.div(
        [attribute.class("py-3 flex justify-center [.htmx-request_&]:hidden")],
        [
          ui.button(
            ui.ButtonLink,
            [
              attribute.type_("button"),
              attribute.class("text-outline font-normal no-underline"),
            ],
            [
              html.text(case error {
                option.None -> "load more"
                option.Some(_) -> "try again"
              }),
            ],
          ),
        ],
      ),
      html.div(
        [
          attribute.role("status"),
          attribute.class("hidden [.htmx-request_&]:block"),
        ],
        [
          html.span([attribute.class("sr-only")], [
            html.text("Loading more sets"),
          ]),
          ..list.repeat(
            html.div(
              [
                attribute.aria_hidden(True),
                attribute.class(
                  "animate-pulse motion-reduce:animate-none h-16 border-b-2 border-dotted border-outline/50",
                ),
              ],
              [],
            ),
            times: 3,
          )
        ],
      ),
    ],
  )
}

pub fn exercise_set_rows_error(
  exercise_id: id.Id(exercise.Exercise),
  cursor: option.Option(workout_set.Cursor),
  message: String,
) -> Element(a) {
  case cursor {
    option.Some(cursor) ->
      sets_load_more(exercise_id, cursor, option.Some(message))
    option.None ->
      html.li([attribute.class("py-4 text-center space-y-2 list-none")], [
        html.p([attribute.role("alert"), attribute.class("text-error")], [
          html.text(message),
        ]),
        ui.link(
          [
            attribute.href(
              "/exercises/" <> int.to_string(id.to_int(exercise_id)),
            ),
          ],
          [html.text("Reload exercise")],
        ),
      ])
  }
}

pub fn detail_error_page() -> Element(a) {
  page_layout([
    html.header([attribute.class("space-y-3"), attribute.role("alert")], [
      html.h1([attribute.class("text-3xl font-semibold")], [
        html.text("Could not load this exercise"),
      ]),
      html.p([attribute.class("text-outline")], [
        html.text("Please try again."),
      ]),
    ]),
  ])
}

pub fn exercise_facts(facts: exercise.Facts, unit: WeightUnit) -> Element(a) {
  html.section([attribute.attribute("aria-labelledby", "exercise-facts")], [
    html.h2(
      [
        attribute.id("exercise-facts"),
        attribute.class(
          "uppercase text-outline border-b-4 border-on-surface text-sm pb-2 w-full",
        ),
      ],
      [html.text("facts")],
    ),
    html.dl(
      [
        attribute.class(
          "py-7 border-b-2 border-dotted border-outline/50 grid grid-cols-2 lg:grid-cols-4 gap-2",
        ),
      ],
      [
        fact(
          element.fragment([
            html.text("best 1"),
            html.abbr(
              [
                attribute.title("repetition maximum"),
                attribute.class("no-underline"),
              ],
              [html.text("rm")],
            ),
          ]),
          case facts.best_one_rep_max {
            option.Some(estimate) -> ui.display_weight(estimate, unit)
            option.None -> html.text("-")
          },
        ),
        fact(html.text("best set"), case facts.best_set {
          option.Some(best) ->
            case weight.in_grams(best.weight) > 0 {
              True ->
                element.fragment([
                  ui.display_weight(best.weight, unit),
                  html.span(
                    [attribute.class("text-sm font-normal text-outline")],
                    [
                      html.text(" * " <> int.to_string(best.repetitions)),
                    ],
                  ),
                ])
              False -> html.text("-")
            }
          option.None -> html.text("-")
        }),
        fact(
          html.abbr(
            [
              attribute.title("average repetitions per set"),
              attribute.class("no-underline"),
            ],
            [html.text("avg reps / set")],
          ),
          case facts.total_sessions {
            0 -> html.text("-")
            _ ->
              html.text(
                facts.average_repetitions *. 10.0
                |> float.round()
                |> int.to_float()
                |> fn(value) { value /. 10.0 }
                |> float.to_string(),
              )
          },
        ),
        fact(html.text("sessions"), case facts.total_sessions {
          0 -> html.text("-")
          count -> html.text(format.integer(count))
        }),
      ],
    ),
  ])
}

fn fact(label: Element(a), value: Element(a)) -> Element(a) {
  html.div([attribute.class("grid gap-1")], [
    html.dt([attribute.class("text-outline text-xs")], [label]),
    html.dd([attribute.class("text-xl font-semibold tabular-nums")], [value]),
  ])
}

pub fn exercise_graph(
  points: List(exercise.GraphPoint),
  unit: WeightUnit,
) -> Element(a) {
  let data =
    points
    |> json.array(of: fn(point) {
      json.object([
        #(
          "date",
          json.string(timestamp.to_rfc3339(point.date, duration.seconds(0))),
        ),
        #("oneRepMax", json.float(weight.in_unit(point.one_rep_max, unit))),
      ])
    })
    |> json.to_string()

  html.section(
    [attribute.attribute("aria-labelledby", "exercise-graph-heading")],
    [
      html.h2(
        [
          attribute.id("exercise-graph-heading"),
          attribute.class(
            "uppercase text-outline border-b-4 border-on-surface text-sm pb-2 w-full",
          ),
        ],
        [
          html.text("1 "),
          html.abbr(
            [
              attribute.title("repetitions maximum"),
              attribute.class("no-underline"),
            ],
            [html.text("rep max")],
          ),
        ],
      ),
      html.script(
        [
          attribute.id("exercise-graph-data"),
          attribute.type_("application/json"),
        ],
        data,
      ),
      html.div(
        [
          attribute.id("exercise-graph"),
          attribute.class(
            "w-full h-72 border-b-2 border-dotted border-outline/50",
          ),
          attribute.attribute("data-unit", weight.unit_abbreviation(unit)),
        ],
        [],
      ),
    ],
  )
}

pub fn exercise_manage(selected_exercise: exercise.Exercise) -> Element(a) {
  html.section(
    [attribute.attribute("aria-labelledby", "exercise-manage-heading")],
    [
      html.h2(
        [
          attribute.id("exercise-manage-heading"),
          attribute.class(
            "uppercase text-outline border-b-4 border-on-surface text-sm pb-2 w-full",
          ),
        ],
        [html.text("manage")],
      ),
      html.div(
        [
          attribute.class(
            "grid lg:grid-cols-[1fr_auto] py-7 border-b-2 border-outline/50 border-dotted gap-3",
          ),
        ],
        [
          html.dl([attribute.class("space-y-1")], [
            html.dt([attribute.class("text-outline text-sm")], [
              html.text("name"),
            ]),
            html.dd([attribute.class("capitalize break-all text-balance")], [
              html.text(selected_exercise.name),
            ]),
          ]),
          ui.link(
            [
              attribute.href(
                "/exercises/"
                <> int.to_string(id.to_int(selected_exercise.id))
                <> "/name",
              ),
              attribute.class("my-auto ml-auto text-sm lg:ml-0"),
            ],
            [html.text("rename")],
          ),
        ],
      ),
      html.div(
        [
          attribute.class(
            "py-7 border-b-2 border-outline/50 border-dotted grid lg:grid-cols-[1fr_auto] gap-y-3 items-center",
          ),
        ],
        [
          html.div([attribute.class("space-y-1")], [
            html.p([attribute.class("text-outline text-sm")], [
              html.text("remove exercise"),
            ]),
            html.p([], [
              html.text("permanently delete this exercise and all its sets."),
            ]),
          ]),
          ui.link(
            [
              attribute.href(
                "/exercises/"
                <> int.to_string(id.to_int(selected_exercise.id))
                <> "/confirm-delete",
              ),
              attribute.class(
                "text-error my-auto ml-auto text-sm lg:ml-0 hover:text-error/80",
              ),
            ],
            [html.text("delete")],
          ),
        ],
      ),
    ],
  )
}

pub fn create_page(form: Form(CreateExercise), tags: List(Tag)) -> Element(a) {
  page_layout([
    html.h1([attribute.class("font-semibold text-3xl")], [
      html.text("new exercise"),
    ]),
    create_form(form, tags),
  ])
}

pub fn edit_name_page(
  form: Form(String),
  exercise_id: id.Id(exercise.Exercise),
) -> Element(a) {
  page_layout([edit_name_form(form, exercise_id)])
}

pub fn confirm_delete_page(
  selected_exercise: exercise.Exercise,
  error: option.Option(String),
) -> Element(a) {
  page_layout([confirm_delete_form(selected_exercise, error)])
}

pub fn confirm_delete_form(
  selected_exercise: exercise.Exercise,
  error: option.Option(String),
) -> Element(a) {
  let path = "/exercises/" <> int.to_string(id.to_int(selected_exercise.id))

  html.form(
    [
      attribute.action(path <> "/delete"),
      attribute.method("post"),
      attribute.attribute("hx-delete", path),
      attribute.attribute("hx-disable", "find button[type='submit']"),
      attribute.attribute("hx-indicator", "find button[type='submit']"),
      attribute.attribute("hx-swap", "outerHTML"),
      attribute.class("flex flex-col gap-10"),
    ],
    [
      html.h1([attribute.class("font-semibold text-3xl")], [
        html.text("remove exercise"),
      ]),
      html.p([attribute.class("text-outline")], [
        html.text("Are you sure you want to remove the exercise "),
        html.strong([attribute.class("text-on-surface break-all")], [
          html.text(selected_exercise.name),
        ]),
        html.text(
          "? This will permanently delete this exercise and all its sets. This action cannot be undone.",
        ),
      ]),
      ui.button(ui.ButtonDestroy, [attribute.type_("submit")], [
        html.text("yes, remove exercise"),
        ui.spinner(),
      ]),
      case error {
        option.Some(message) ->
          ui.alert(ui.AlertError, [], [
            ui.alert_title(html.text("Could not remove your exercise")),
            ui.alert_description([], html.text(message)),
          ])
        option.None -> element.none()
      },
      ui.link([attribute.href(path), attribute.class("ml-auto")], [
        html.text("cancel"),
      ]),
    ],
  )
}

pub fn edit_name_form(
  form: Form(String),
  exercise_id: id.Id(exercise.Exercise),
) -> Element(a) {
  let exercise_path = "/exercises/" <> int.to_string(id.to_int(exercise_id))
  let path = exercise_path <> "/name"
  let name_error = list.first(form.field_error_messages(form, "name"))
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
        html.text("rename exercise"),
      ]),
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
      case root_error {
        Ok(message) ->
          ui.alert(ui.AlertError, [], [
            ui.alert_title(html.text("Could not rename your exercise")),
            ui.alert_description([], html.text(message)),
          ])
        Error(_) -> element.none()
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

pub fn exercise_tags(
  exercise_id: id.Id(exercise.Exercise),
  tags: List(Tag),
  selected_tag_ids: List(id.Id(Tag)),
) -> Element(a) {
  html.section(
    [attribute.attribute("aria-labelledby", "exercise-tags-heading")],
    [
      html.h2(
        [
          attribute.id("exercise-tags-heading"),
          attribute.class(
            "uppercase text-outline border-b-4 border-on-surface text-sm pb-2 w-full",
          ),
        ],
        [html.text("tags")],
      ),
      exercise_tags_form(exercise_id, tags, selected_tag_ids, option.None),
    ],
  )
}

pub fn exercise_tags_form(
  exercise_id: id.Id(exercise.Exercise),
  tags: List(Tag),
  selected_tag_ids: List(id.Id(Tag)),
  error: option.Option(String),
) -> Element(a) {
  html.form(
    [
      attribute.id("exercise-tags-form"),
      attribute.attribute("aria-labelledby", "exercise-tags-heading"),
      attribute.attribute(
        "hx-patch",
        "/exercises/" <> int.to_string(id.to_int(exercise_id)) <> "/tags",
      ),
      attribute.attribute("hx-trigger", "change"),
      attribute.attribute("hx-swap", "outerHTML"),
      attribute.attribute("hx-target", "#exercise-tags-form"),
      attribute.attribute("hx-disable", "findAll input"),
      attribute.class(
        "py-7 border-b-2 border-dotted border-outline/50 flex flex-wrap gap-2",
      ),
    ],
    list.append(
      list.map(tags, fn(tag) {
        tag_option(tag, "tag_ids", list.contains(selected_tag_ids, tag.id))
      }),
      [
        case error {
          option.None -> element.none()
          option.Some(message) ->
            html.p(
              [
                attribute.role("alert"),
                attribute.class("w-full text-error text-sm"),
              ],
              [
                html.text(message),
              ],
            )
        },
      ],
    ),
  )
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

fn field_error(form: Form(value), field: String) -> Element(a) {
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
        attribute.id("exercises-page"),
        attribute.class(
          "flex flex-col py-10 px-5 lg:px-10 gap-10 lg:gap-20 max-w-3xl mx-auto my-10 lg:my-20",
        ),
      ],
      children,
    ),
  ])
}
