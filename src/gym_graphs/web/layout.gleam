import lustre/attribute
import lustre/element.{type Element}
import lustre/element/html

pub fn document(children: List(Element(a))) -> Element(a) {
  html.html([attribute.lang("en")], [
    html.head([], [
      html.meta([attribute.charset("utf-8")]),
      html.meta([
        attribute.name("viewport"),
        attribute.content("width=device-width, initial-scale=1"),
      ]),
      html.link([
        attribute.href("/static/styles.css"),
        attribute.rel("stylesheet"),
      ]),
      html.script(
        [
          attribute.src("https://cdn.jsdelivr.net/npm/htmx.org@4.0.2"),
          attribute.integrity(
            "sha384-6NzMyCdh08UZ4b4M17SJJKQLdDijx4z2IqqKLKD0Q/PzCFQLpFuk3konY0WgqbTy",
          ),
          attribute.crossorigin("anonymous"),
        ],
        "",
      ),
      html.script([attribute.src("/static/js/theme.js")], ""),
      html.script([attribute.src("https://cdn.jsdelivr.net/npm/d3@7")], ""),
      html.script(
        [
          attribute.src("/static/js/one-rep-max-chart.js"),
          attribute.attribute("defer", ""),
        ],
        "",
      ),
      html.script(
        [
          attribute.src("/static/js/exercise-graph.js"),
          attribute.attribute("defer", ""),
        ],
        "",
      ),
      html.title([], "Gym Graphs"),
    ]),
    html.body(
      [attribute.class("bg-surface text-on-surface pb-20 lg:pb-0")],
      children,
    ),
  ])
}
