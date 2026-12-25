# Overview: the effect at full width, the groups and the exceedance curve
# below, in one figure to share.

draw_overview <- function(ctx) {
  style <- ctx$style
  effect <- draw_effect(ctx) +
    ggplot2::theme(plot.margin = ggplot2::margin(8, 14, 14, 12))
  values <- (ctx$fit$family %||% "student") == "student" &&
    !means_only(ctx$fit)
  # The lower panels have half the width of the figure each, and are about an
  # inch high.
  narrow <- ctx
  narrow$figure_width <- (style$width %||% chart_width) / 2
  narrow$panel_height <- 1
  groups <- if (values) {
    superiority <- stats::median(compare_groups(ctx$draws)$superiority)
    suppressMessages(draw_groups(narrow)) +
      ggplot2::labs(
        title = wrap_text(
          superiority_sentence(ctx, superiority, "The groups: a random "),
          width = 41
        ),
        subtitle = NULL
      )
  } else {
    centers <- draw_centers(ctx)
    centers +
      ggplot2::labs(
        title = wrap_text(centers$labels$title, width = 41), subtitle = NULL
      )
  }
  groups <- groups +
    ggplot2::theme(plot.title = ggplot2::element_text(size = ggplot2::rel(0.9)))
  exceedance <- draw_exceedance(narrow) +
    ggplot2::labs(
      title = if (ctx$better == "lower") {
        "Probability of a smaller difference"
      } else {
        "Probability of a larger difference"
      },
      subtitle = NULL
    ) +
    ggplot2::theme(plot.title = ggplot2::element_text(size = ggplot2::rel(0.9)))
  half <- style
  half$width <- if (!is.null(style$width)) style$width / 2
  groups$labels <- wrap_labels(groups$labels, half)
  exceedance$labels <- wrap_labels(exceedance$labels, half)
  # Explicit calls: the operators of patchwork work only once its namespace
  # is loaded.
  bottom <- patchwork::wrap_plots(groups, exceedance, ncol = 2)
  background <- ggplot2::theme(plot.background = ggplot2::element_rect(
    fill = style$background %||% style$paper,
    color = NA
  ))
  patchwork::wrap_plots(effect, bottom, ncol = 1, heights = c(1.2, 1)) +
    patchwork::plot_annotation(theme = background) &
    ggplot2::labs(alt = alt_text(ctx, "Overview of the effect"))
}
