# Survival: the share of units without the event at each time up to the
# horizon, for each arm, with its posterior band. The area under each curve
# up to the horizon is the arm's restricted mean survival time (Royston &
# Parmar, 2013), so the gap between the curves is the difference the title
# reports.

compute_survival <- function(ctx) {
  fit <- ctx$fit
  times <- seq(0, fit$horizon, length.out = 120)
  curves <- dplyr::bind_rows(lapply(seq_len(nrow(fit$arms)), function(k) {
    draws <- survival_curve(fit$steps[[k]], fit$curve, times)
    tibble::tibble(
      arm = fit$arms$name[k],
      time = times,
      median = apply(draws, 2, stats::median),
      lower = apply(draws, 2, stats::quantile, probs = 0.025, names = FALSE),
      upper = apply(draws, 2, stats::quantile, probs = 0.975, names = FALSE)
    )
  }))
  ends <- curves[curves$time == fit$horizon, ]
  ends$label_y <- spread_labels(ends$median, 0.14 * (1 - min(curves$lower)))
  list(curves = curves, ends = ends)
}

# Heights for the labels, at least `gap` apart and in the order of the curves.
# Labels that would touch are moved as a block around their middle.
spread_labels <- function(y, gap) {
  order <- order(y)
  block <- seq_along(y)
  height <- y[order]
  repeat {
    middle <- tapply(y[order], block, mean)[as.character(block)]
    place <- stats::ave(height, block, FUN = seq_along)
    size <- stats::ave(height, block, FUN = length)
    height <- as.vector(middle) + (place - (size + 1) / 2) * gap
    touching <- which(diff(height) < gap - 1e-12)
    if (length(touching) == 0) break
    above <- block[touching[1] + 1]
    block[block == above] <- block[touching[1]]
  }
  height[order(order)]
}

draw_survival <- function(ctx) {
  data <- compute_survival(ctx)
  style <- ctx$style
  fit <- ctx$fit
  # With more than two arms, the two that the title compares carry color and
  # bands; the others stay grey behind them.
  arms <- fit$arms$name
  arm_colors <- stats::setNames(rep(style$muted, length(arms)), arms)
  arm_colors[[ctx$reference]] <- style$reference
  arm_colors[[ctx$treatment]] <- style$treatment
  compared <- data$curves$arm %in% c(ctx$reference, ctx$treatment)
  horizon <- format(signif(fit$horizon, 4))
  title <- chart_title(ctx)
  subtitle <- wrap_text(paste0(
    "Difference in mean time without the event up to ", horizon, ". ",
    "Lines: posterior median of the share of units still without the ",
    "event at each time. Bands: 95% equal-tailed intervals at each time. ",
    "The area under each line up to ", horizon, " is the arm's restricted ",
    "mean time; the difference between the areas is the effect.",
    if (length(arms) > 2) {
      paste0(
        " In grey: the arms that the title does not compare; choose with ",
        "contrast."
      )
    }
  ))
  ggplot2::ggplot(
    data$curves,
    ggplot2::aes(.data$time, .data$median, color = .data$arm)
  ) +
    ggplot2::geom_ribbon(
      data = data$curves[compared, ],
      ggplot2::aes(ymin = .data$lower, ymax = .data$upper, fill = .data$arm),
      alpha = 0.18, color = NA
    ) +
    ggplot2::geom_line(linewidth = 1) +
    ggplot2::geom_text(
      data = data$ends,
      ggplot2::aes(
        y = .data$label_y,
        label = paste0(short_name(.data$arm), " ", format_percent(.data$median))
      ),
      hjust = 0, nudge_x = 0.01 * fit$horizon, size = 3.8,
      fontface = "bold"
    ) +
    ggplot2::scale_color_manual(values = arm_colors) +
    ggplot2::scale_fill_manual(values = arm_colors) +
    ggplot2::scale_x_continuous(
      labels = axis_number, expand = ggplot2::expansion(c(0, 0.32))
    ) +
    ggplot2::scale_y_continuous(
      labels = function(x) paste0(100 * x, "%"),
      expand = ggplot2::expansion(c(0.1, 0.02))
    ) +
    ggplot2::labs(
      title = title,
      subtitle = subtitle,
      x = fit$names$outcome,
      y = "Without the event",
      alt = paste0(
        "Survival curves of ", ctx$reference, " and ", ctx$treatment,
        " up to ", horizon, ". ", title, "."
      )
    ) +
    theme_best(style) +
    ggplot2::theme(legend.position = "none")
}

# References ----------------------------------------------------------------
#
# Royston, P., & Parmar, M. K. B. (2013). Restricted mean survival time: An
# alternative to the hazard ratio for the design and analysis of randomized
# trials with a time-to-event outcome. BMC Medical Research Methodology, 13,
# 152. https://doi.org/10.1186/1471-2288-13-152
