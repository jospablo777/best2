# Exceedance: probability that the metric is above each value, with points
# at the comparison value and at the upper ROPE limit.

compute_exceedance <- function(ctx) {
  sorted <- sort(ctx$value)
  inner <- stats::quantile(sorted, c(0.001, 0.999), names = FALSE)
  view <- effect_view(ctx, inner + c(-0.1, 0.1) * diff(inner))
  x <- seq(view$limits[1], view$limits[2], length.out = 400)
  # The probability on the side that favours the treatment: above each value
  # when higher is better, below it when lower is better.
  lower <- ctx$better == "lower"
  side <- function(v) {
    below <- findInterval(v, sorted, left.open = TRUE) / length(sorted)
    if (lower) below else 1 - findInterval(v, sorted) / length(sorted)
  }
  limit <- if (lower) ctx$rope[1] else ctx$rope[2]
  marks <- unique(c(ctx$comparison, limit))
  marks <- marks[marks >= view$limits[1] & marks <= view$limits[2]]
  list(
    line = tibble::tibble(x = x, y = side(x)),
    marks = tibble::tibble(x = marks, y = side(marks)),
    view = view,
    word = if (lower) "below" else "above"
  )
}

draw_exceedance <- function(ctx) {
  data <- compute_exceedance(ctx)
  style <- ctx$style
  if (style$preset == "kruschke") {
    line_color <- "skyblue4"
  } else {
    line_color <- style$treatment
  }
  marks <- data$marks
  marks$label <- paste0(
    format_percent(marks$y), " ", data$word, " ",
    format_limit(marks$x)
  )
  # Labels near the right edge sit to the left of their point.
  span <- diff(data$view$limits)
  marks$hjust <- ifelse(marks$x > data$view$limits[2] - 0.3 * span, 1.1, -0.1)
  # Labels sit to the right of the point, or below it where the line is flat
  # near 100%.
  marks$vjust <- ifelse(marks$y > 0.9, 1.6, -0.6)
  # Marks at similar heights get staggered labels so they never overlap.
  if (nrow(marks) > 1) {
    marks <- marks[order(marks$x), ]
    for (i in seq_len(nrow(marks))[-1]) {
      if (abs(marks$y[i] - marks$y[i - 1]) < 0.12) {
        step <- if (marks$y[i] > 0.9) 1.6 else -1.6
        marks$vjust[i] <- marks$vjust[i - 1] + step
      }
    }
  }
  plot <- ggplot2::ggplot(data$line, ggplot2::aes(.data$x, .data$y))
  if (!is.null(ctx$rope)) {
    plot <- plot + ggplot2::annotate(
      "rect",
      xmin = ctx$rope[1], xmax = ctx$rope[2], ymin = -Inf, ymax = Inf,
      fill = style$band
    )
  }
  plot <- plot +
    ggplot2::geom_vline(
      xintercept = ctx$comparison, color = style$ink,
      linewidth = 0.4
    ) +
    ggplot2::geom_line(color = line_color, linewidth = 1.1) +
    ggplot2::geom_point(
      data = marks, shape = 21, size = 3, fill = line_color,
      color = style$paper, stroke = 1
    ) +
    ggplot2::geom_text(
      data = marks,
      ggplot2::aes(
        label = .data$label, vjust = .data$vjust,
        hjust = .data$hjust
      ),
      size = 3.5, color = style$ink
    ) +
    ggplot2::scale_y_continuous(
      breaks = seq(0, 1, 0.25), labels = function(v) paste0(100 * v, "%"),
      limits = c(0, 1.05)
    ) +
    ggplot2::coord_cartesian(xlim = data$view$limits) +
    ggplot2::labs(
      title = paste(
        "Probability that the difference is", data$word,
        "each value"
      ),
      subtitle = wrap_text(paste0(
        chart_title(ctx), ". Read the line at the ",
        "smallest difference that matters. ", reference_marks(ctx)
      )),
      x = ctx$axis_label,
      y = NULL,
      alt = alt_text(ctx, "Exceedance curve of the posterior")
    )
  if (style$preset == "kruschke") {
    plot + theme_kruschke(style) +
      ggplot2::theme(
        axis.text.y = ggplot2::element_text(),
        axis.line.y = ggplot2::element_line()
      )
  } else {
    plot + theme_best(style)
  }
}
