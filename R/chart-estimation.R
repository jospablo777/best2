# Estimation: observations of each arm next to the posterior of the
# difference, on an axis whose zero is the reference center (Ho et al., 2019,
# Fig. 1e). Both panels share the scale, so distances can be compared.

compute_estimation <- function(ctx) {
  fit <- ctx$fit
  observed <- fit$sample %||% tibble::tibble(
    arm = character(),
    value = numeric()
  )
  observed$position <- match(observed$arm, fit$arms$name)
  observed$position <- observed$position + with_package_seed(2, {
    stats::runif(nrow(observed), -0.28, 0.28)
  })
  centers <- tibble::tibble(
    arm = fit$arms$name,
    position = seq_len(2),
    mu = c(
      stats::median(ctx$draws$mu_reference),
      stats::median(ctx$draws$mu_treatment)
    )
  )
  quantiles <- fit$quantiles
  view <- range(
    quantiles$value[quantiles$prob %in% c(0.02, 0.98)],
    centers$mu
  )
  view <- view + c(-0.05, 0.05) * diff(view)
  reference_center <- centers$mu[1]
  estimate <- stats::density(ctx$value, adjust = 1.4, n = 512)
  curve <- tibble::tibble(
    x = estimate$y / max(estimate$y),
    y = estimate$x + reference_center
  )
  interval_share <- diff(ctx$limits) / diff(view)
  list(
    observed = observed, centers = centers, view = view,
    reference_center = reference_center, curve = curve,
    enlarge = interval_share < 0.15
  )
}

draw_estimation <- function(ctx) {
  data <- compute_estimation(ctx)
  style <- ctx$style
  fit <- ctx$fit
  arm_colors <- stats::setNames(
    c(style$reference, style$treatment),
    fit$arms$name
  )
  labels <- paste0(
    short_name(fit$arms$name), "\nn = ",
    commas(fit$arms$n)
  )
  left <- ggplot2::ggplot(
    data$observed,
    ggplot2::aes(.data$position, .data$value, color = .data$arm)
  ) +
    ggplot2::geom_hline(
      yintercept = data$reference_center, linetype = "22",
      color = style$muted, linewidth = 0.4
    ) +
    ggplot2::geom_point(size = 1, alpha = 0.45, stroke = 0) +
    ggplot2::geom_segment(
      data = data$centers,
      ggplot2::aes(
        x = .data$position - 0.32, xend = .data$position + 0.32,
        y = .data$mu, yend = .data$mu
      ),
      color = style$ink, linewidth = 1.1, inherit.aes = FALSE
    ) +
    ggplot2::scale_color_manual(values = arm_colors) +
    ggplot2::scale_x_continuous(
      breaks = 1:2, labels = labels,
      limits = c(0.5, 2.5)
    ) +
    ggplot2::scale_y_continuous(labels = axis_number) +
    ggplot2::coord_cartesian(ylim = data$view) +
    ggplot2::labs(x = NULL, y = outcome_label(fit)) +
    theme_best(style)
  right <- difference_panel(ctx, data, data$view, style, "Difference")
  panels <- list(left, right)
  widths <- c(3, 1)
  if (data$enlarge) {
    margin <- diff(ctx$limits) * 0.6
    zoom_view <- c(ctx$limits[1] - margin, ctx$limits[2] + margin) +
      data$reference_center
    zoom <- round(diff(data$view) / diff(zoom_view))
    panels[[3]] <- difference_panel(
      ctx, data, zoom_view, style, paste0("Enlarged ", zoom, "x")
    )
    widths <- c(3, 1, 1)
  }
  text <- wrap_labels(list(
    title = chart_title(ctx),
    subtitle = wrap_text(paste0(
      sub("([^.])$", "\\1.", chart_subtitle(ctx)),
      " The difference axis starts at the center of ", ctx$reference, ".",
      adjusted_sentence(fit)
    ))
  ), style)
  patchwork::wrap_plots(panels, widths = widths) +
    patchwork::plot_annotation(
      title = text$title, subtitle = text$subtitle,
      theme = theme_look(style)
    ) &
    ggplot2::labs(alt = alt_text(ctx, "Estimation plot"))
}

difference_panel <- function(ctx, data, view, style, title) {
  breaks <- pretty(view - data$reference_center, n = 5)
  panel <- ggplot2::ggplot(data$curve, ggplot2::aes(.data$x * 0.5, .data$y))
  if (!is.null(ctx$rope)) {
    panel <- panel + ggplot2::annotate(
      "rect",
      ymin = ctx$rope[1] + data$reference_center,
      ymax = ctx$rope[2] + data$reference_center,
      xmin = -Inf, xmax = Inf, fill = style$band
    )
  }
  panel +
    ggplot2::geom_hline(
      yintercept = data$reference_center, linetype = "22",
      color = style$muted, linewidth = 0.4
    ) +
    ggplot2::geom_polygon(fill = style$treatment, alpha = 0.35) +
    ggplot2::annotate(
      "segment",
      x = 0, xend = 0,
      y = ctx$limits[1] + data$reference_center,
      yend = ctx$limits[2] + data$reference_center,
      color = style$ink, linewidth = 1.1
    ) +
    ggplot2::annotate(
      "point",
      x = 0, y = ctx$median + data$reference_center,
      size = 2.6, color = style$ink
    ) +
    ggplot2::scale_x_continuous(breaks = NULL, limits = c(-0.1, 0.6)) +
    ggplot2::scale_y_continuous(
      position = "right",
      breaks = breaks + data$reference_center,
      labels = format_limit(breaks)
    ) +
    ggplot2::coord_cartesian(ylim = view) +
    ggplot2::labs(x = title, y = NULL) +
    theme_best(style)
}

# References ----------------------------------------------------------------
#
# Ho, J., Tumkaya, T., Aryal, S., Choi, H., & Claridge-Chang, A. (2019).
# Moving beyond P values: data analysis with estimation graphics. Nature
# Methods, 16, 565-566. https://doi.org/10.1038/s41592-019-0470-3
