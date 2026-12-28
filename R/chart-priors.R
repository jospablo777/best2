# Priors: the difference under each prior of best_sensitivity(method =
# "refit"), one row per prior with the default first, on the axis of the
# effect chart.

draw_priors <- function(sensitivity,
                        style = getOption("best2.style", "modern")) {
  style <- resolve_style(style)
  rows <- tibble::as_tibble(unclass(sensitivity))
  rows$prior <- factor(rows$prior, levels = rev(rows$prior))
  rows$label <- ifelse(
    is.na(rows$p_inside),
    "",
    paste0(format_percent(rows$p_inside), " too small to matter")
  )
  limits <- range(rows$lower, rows$upper, 0)
  span <- diff(limits)
  ggplot2::ggplot(rows, ggplot2::aes(y = .data$prior)) +
    ggplot2::geom_vline(xintercept = 0, color = style$ink, linewidth = 0.4) +
    ggplot2::geom_segment(
      ggplot2::aes(
        x = .data$lower, xend = .data$upper,
        yend = .data$prior
      ),
      linewidth = 1.6, color = style$treatment
    ) +
    ggplot2::geom_point(ggplot2::aes(x = .data$median),
      shape = 21, size = 3,
      fill = style$paper, color = style$ink, stroke = 1
    ) +
    ggplot2::geom_text(
      ggplot2::aes(x = limits[2] + 0.02 * span, label = .data$label),
      hjust = 0, size = 3.2, color = style$muted
    ) +
    ggplot2::scale_x_continuous(
      labels = axis_number,
      expand = ggplot2::expansion(mult = c(0.05, 0.35))
    ) +
    ggplot2::labs(
      title = "The difference under other priors",
      subtitle = paste(
        "Median and", interval_label(), "of the difference for each prior."
      ),
      x = "Difference",
      y = NULL,
      alt = paste(
        "Median and", interval_label(), "of the difference under",
        nrow(rows), "priors."
      )
    ) +
    theme_best(style)
}
