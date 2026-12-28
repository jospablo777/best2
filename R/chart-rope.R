# ROPE: posterior probability that the difference lies within plus or minus
# w, for w from zero to the 99% limit of the absolute difference. Shows how
# the answer depends on the choice of region (Kruschke, 2011, p. 311).

compute_rope <- function(ctx) {
  absolute <- sort(abs(ctx$value))
  upper <- stats::quantile(absolute, 0.99, names = FALSE)
  w <- seq(0, upper, length.out = 300)
  list(
    curve = tibble::tibble(
      w = w,
      p = findInterval(w, absolute) / length(absolute)
    ),
    chosen = if (is.null(ctx$rope)) NULL else max(abs(ctx$rope)),
    upper = upper
  )
}

# The label of the chosen ROPE: right of its point, or, when the point is in
# the right part of the chart, where that label would run off the edge, left
# of the foot of the dashed line, a corner the curve never enters.
rope_label <- function(data, p_chosen, style) {
  at_edge <- data$chosen > 0.6 * data$upper
  ggplot2::annotate(
    "text",
    x = data$chosen, y = if (at_edge) 0 else p_chosen,
    label = paste0(
      "Your ROPE, +/-", format_limit(data$chosen), ": ",
      format_percent(p_chosen)
    ),
    hjust = if (at_edge) 1.06 else -0.08, vjust = if (at_edge) -0.8 else 1.4,
    size = 3.5, color = style$ink
  )
}

draw_rope <- function(ctx) {
  data <- compute_rope(ctx)
  style <- ctx$style
  plot <- ggplot2::ggplot(data$curve, ggplot2::aes(.data$w, .data$p)) +
    ggplot2::geom_line(color = style$rope, linewidth = 1.1)
  # With several comparisons the chart says which one it draws.
  subject <- if (nrow(ctx$fit$arms) > 2) {
    paste(ctx$treatment, "minus", ctx$reference)
  } else {
    "the difference"
  }
  subtitle <- wrap_text(paste(
    "Probability that", subject, "is within plus or minus each value"
  ))
  if (!is.null(data$chosen) && data$chosen <= data$upper) {
    p_chosen <- findInterval(data$chosen, sort(abs(ctx$value))) /
      length(ctx$value)
    plot <- plot +
      ggplot2::annotate(
        "segment",
        x = data$chosen, xend = data$chosen, y = 0, yend = p_chosen,
        linetype = "22", color = style$muted
      ) +
      ggplot2::annotate(
        "point",
        x = data$chosen, y = p_chosen, shape = 21, size = 3,
        fill = style$rope, color = style$paper, stroke = 1
      ) +
      rope_label(data, p_chosen, style)
  }
  plot +
    ggplot2::scale_y_continuous(
      breaks = seq(0, 1, 0.25), labels = function(v) paste0(100 * v, "%"),
      limits = c(0, 1)
    ) +
    ggplot2::scale_x_continuous(labels = axis_number) +
    ggplot2::labs(
      title = "How the answer depends on the width of the ROPE",
      subtitle = subtitle,
      x = paste("Half-width of the ROPE, in", ctx$outcome),
      y = NULL,
      alt = paste(
        "Probability that the difference is within plus or minus w, for",
        "each half-width w.", chart_title(ctx)
      )
    ) +
    theme_best(style)
}

# References ----------------------------------------------------------------
#
# Kruschke, J. K. (2011). Bayesian assessment of null values via parameter
# estimation and model comparison. Perspectives on Psychological Science,
# 6(3), 299-312. https://doi.org/10.1177/1745691611406925
