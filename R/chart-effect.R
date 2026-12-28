# Effect: density of the posterior filled by zone, with 50, 80 and 95%
# credible intervals (HDI by default) as bars of decreasing thickness and the
# median as a dot, explained by a legend under the chart, and the
# probability of each zone above it.

compute_effect <- function(ctx) {
  # Bandwidth multiplier 1.4: bumps from Monte Carlo noise would read as
  # features of the result.
  estimate <- stats::density(ctx$value, adjust = 1.4, n = 1024)
  inner <- stats::quantile(ctx$value, c(0.001, 0.999), names = FALSE)
  keep <- estimate$x >= inner[1] - 0.1 * diff(inner) &
    estimate$x <= inner[2] + 0.1 * diff(inner)
  curve <- tibble::tibble(
    x = estimate$x[keep],
    y = estimate$y[keep] / max(estimate$y[keep])
  )
  curve$zone <- zone_of(curve$x, ctx)
  # Points at the zone boundaries keep the filled areas joined.
  edges <- intersect(c(ctx$rope, ctx$comparison), range(curve$x))
  intervals <- tibble::tibble(mass = c(0.95, 0.8, 0.5))
  limits <- vapply(intervals$mass, function(m) {
    posterior_interval(ctx$value, m)
  }, numeric(2))
  intervals$lower <- limits[1, ]
  intervals$upper <- limits[2, ]
  view <- effect_view(ctx, range(curve$x))
  probabilities <- zone_probabilities(ctx)
  view$limits <- room_for_labels(view$limits, ctx, probabilities)
  list(
    curve = curve, intervals = intervals, view = view,
    probabilities = probabilities, edges = edges
  )
}

draw_effect <- function(ctx) {
  data <- compute_effect(ctx)
  style <- ctx$style
  colors <- zone_colors(ctx)
  curve <- data$curve
  # Duplicate boundary points so each zone's area ends exactly at the limit.
  if (length(data$edges) > 0) {
    boundary <- lapply(data$edges, function(e) {
      y <- stats::approx(curve$x, curve$y, xout = e)$y
      tibble::tibble(x = e, y = y, zone = c(
        zone_of(e - 1e-9, ctx),
        zone_of(e + 1e-9, ctx)
      ))
    })
    curve <- dplyr::arrange(dplyr::bind_rows(curve, boundary), .data$x)
  }
  p <- data$probabilities
  labels <- zone_labels(ctx, p, data$view$limits)
  widths <- c(`50%` = 4.2, `80%` = 2.2, `95%` = 0.8)
  plot <- ggplot2::ggplot(curve, ggplot2::aes(.data$x, .data$y))
  if (!is.null(ctx$rope)) {
    plot <- plot + ggplot2::annotate(
      "rect",
      xmin = ctx$rope[1], xmax = ctx$rope[2], ymin = -Inf, ymax = Inf,
      fill = style$band
    )
  }
  plot <- plot +
    ggplot2::annotate(
      "segment",
      x = ctx$comparison, xend = ctx$comparison, y = -Inf, yend = 1.05,
      color = style$ink, linewidth = 0.4
    ) +
    ggplot2::geom_area(
      ggplot2::aes(fill = .data$zone, group = .data$zone),
      alpha = 0.5, position = "identity"
    ) +
    ggplot2::geom_line(color = style$ink, linewidth = 0.5, alpha = 0.6) +
    ggplot2::geom_segment(
      data = data$intervals,
      ggplot2::aes(
        x = .data$lower, xend = .data$upper, y = -0.07, yend = -0.07,
        linewidth = factor(.data$mass, c(0.5, 0.8, 0.95), names(widths))
      ),
      color = style$ink,
      lineend = "butt",
      inherit.aes = FALSE
    ) +
    # The median is a short mark on the interval, not a full-height line
    # (Kale et al., 2021).
    ggplot2::geom_point(
      data = tibble::tibble(x = ctx$median, y = -0.07),
      ggplot2::aes(.data$x, .data$y, shape = "median"),
      size = 3.4, stroke = 1, fill = style$paper, color = style$ink,
      inherit.aes = FALSE
    ) +
    ggplot2::scale_linewidth_manual(
      name = if (interval_type() == "hdi") {
        "Highest density intervals (HDI):"
      } else {
        "Equal-tailed intervals (ETI):"
      },
      values = widths,
      guide = ggplot2::guide_legend(
        order = 1,
        override.aes = list(color = style$ink)
      )
    ) +
    ggplot2::scale_shape_manual(
      name = NULL,
      values = c(median = 21),
      guide = ggplot2::guide_legend(order = 2)
    ) +
    ggplot2::scale_fill_manual(values = colors, guide = "none") +
    ggplot2::scale_y_continuous(
      breaks = NULL, limits = c(-0.12, 1.38),
      expand = ggplot2::expansion(0)
    ) +
    ggplot2::coord_cartesian(xlim = data$view$limits) +
    ggplot2::scale_x_continuous(labels = axis_number) +
    ggplot2::labs(
      title = chart_title(ctx),
      subtitle = wrap_text(paste(
        "Posterior of the difference: taller where the difference is more",
        "likely.", reference_marks(ctx)
      )),
      x = ctx$axis_label,
      y = NULL,
      alt = alt_text(ctx, "Density of the posterior")
    ) +
    theme_best(style) +
    ggplot2::theme(
      panel.grid.major.y = ggplot2::element_blank(),
      legend.position = "bottom",
      legend.justification = "left",
      legend.title = ggplot2::element_text(
        color = style$muted,
        size = ggplot2::rel(0.85)
      ),
      legend.text = ggplot2::element_text(
        color = style$muted,
        size = ggplot2::rel(0.85)
      ),
      legend.key.width = ggplot2::unit(22 * (style$text_scale %||% 1), "pt"),
      legend.title.position = if (is.null(style$width)) "left" else "top",
      legend.margin = ggplot2::margin(0, 0, 0, 0)
    )
  if (nrow(labels) > 0) {
    plot <- plot + ggplot2::geom_text(
      data = labels,
      ggplot2::aes(
        x = .data$x, y = 1.33, label = .data$label,
        hjust = .data$hjust
      ),
      color = labels$color, size = 3.5 * (style$text_scale %||% 1),
      lineheight = 0.95, vjust = 1,
      inherit.aes = FALSE
    )
  }
  if (!is.null(data$view$arrow)) {
    plot <- plot + edge_arrow(data$view, style)
  }
  plot
}

# Probability labels above each zone, aligned with it. A zone with less than
# 1% has no label.
zone_labels <- function(ctx, p, limits) {
  colors <- zone_colors(ctx)
  rope <- ctx$rope %||% rep(ctx$comparison, 2)
  lower_edge <- max(limits[1], rope[1])
  upper_edge <- min(limits[2], rope[2])
  span <- diff(limits)
  rows <- list()
  if (p[["lower"]] >= 0.01 && rope[1] > limits[1]) {
    rows$lower <- tibble::tibble(
      x = lower_edge - 0.015 * span, hjust = 1, zone = "lower"
    )
  }
  if (!is.null(ctx$rope) && p[["inside"]] >= 0.01) {
    rows$inside <- tibble::tibble(
      x = (lower_edge + upper_edge) / 2, hjust = 0.5, zone = "inside"
    )
  }
  if (p[["higher"]] >= 0.01 && rope[2] < limits[2]) {
    rows$higher <- tibble::tibble(
      x = upper_edge + 0.015 * span, hjust = 0, zone = "higher"
    )
  }
  if (length(rows) == 0) {
    return(tibble::tibble(
      x = numeric(), hjust = numeric(), label = character(),
      color = character()
    ))
  }
  out <- dplyr::bind_rows(rows)
  out$label <- paste0(
    format_percent(p[out$zone]), "\n",
    vapply(out$zone, function(z) {
      zone_text(ctx, z, short = !is.null(ctx$style$width))
    }, character(1))
  )
  out$color <- unname(colors[out$zone])
  out$color[out$zone == "inside"] <- ctx$style$muted
  out
}

edge_arrow <- function(view, style) {
  left <- grepl("left", view$arrow)
  x <- if (left) view$limits[1] else view$limits[2]
  ggplot2::annotate(
    "text",
    x = x, y = 0.55, label = paste0(
      if (left) "\u2190 " else "",
      view$arrow, if (left) "" else " \u2192"
    ),
    hjust = if (left) 0 else 1, size = 3.2, color = style$muted
  )
}

# Widens the axis so a labelled outer zone has room for its text: a quarter of
# the width beside the ROPE limit.
room_for_labels <- function(limits, ctx, p) {
  rope <- ctx$rope %||% rep(ctx$comparison, 2)
  span <- diff(limits)
  if (p[["higher"]] >= 0.01 && limits[2] - rope[2] < 0.25 * span) {
    limits[2] <- rope[2] + 0.25 * span
  }
  if (p[["lower"]] >= 0.01 && rope[1] - limits[1] < 0.25 * span) {
    limits[1] <- rope[1] - 0.25 * span
  }
  limits
}

# References ----------------------------------------------------------------
#
# Kale, A., Kay, M., & Hullman, J. (2021). Visual reasoning strategies for
# effect size judgments and decisions. IEEE Transactions on Visualization and
# Computer Graphics, 27(2), 272-282. https://doi.org/10.1109/TVCG.2020.3030335
