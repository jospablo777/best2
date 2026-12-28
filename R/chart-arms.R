# Charts of fits with three or more arms: every treatment against the
# reference, the groups in rows, the shared-control estimation plot and the
# overview that puts them together.

# Which arm is the best, and how sure the fit is.
best_arm <- function(fit) {
  centers <- arm_centers(fit)
  if (fit$better == "lower") centers <- -centers
  wins <- tabulate(
    max.col(centers, ties.method = "first"),
    nbins = ncol(centers)
  ) / nrow(centers)
  list(arm = fit$arms$name[which.max(wins)], p = max(wins), p_best = wins)
}

best_arm_title <- function(fit) {
  best <- best_arm(fit)
  paste0(best$arm, " is the best with probability ", format_percent(best$p))
}

arm_palette <- function(fit, style) {
  k <- nrow(fit$arms)
  stats::setNames(
    c(style$reference, rep(style$treatment, k - 1)), fit$arms$name
  )
}

# Density of each column of `draws`, with height 1, as a polygon standing on
# the row `position`.
density_rows <- function(draws, position, height = 0.8, n = 256) {
  dplyr::bind_rows(lapply(seq_len(ncol(draws)), function(j) {
    d <- stats::density(draws[, j], n = n, adjust = 1.2)
    tibble::tibble(
      arm = colnames(draws)[j], x = d$x, base = position[j],
      y = position[j] + height * d$y / max(d$y)
    )
  }))
}

# Every treatment against the reference ----------------------------------------

draw_arms <- function(ctx) {
  fit <- ctx$fit
  style <- ctx$style
  centers <- arm_centers(fit)
  k <- ncol(centers)
  difference <- centers[, -1, drop = FALSE] - centers[, 1]
  # The first treatment is the top row.
  position <- rev(seq_len(k - 1))
  curves <- density_rows(difference, position, height = 0.62)
  rows <- tibble::tibble(
    arm = colnames(difference), position = position,
    median = apply(difference, 2, stats::median),
    lower = apply(difference, 2, function(d) posterior_interval(d)[1]),
    upper = apply(difference, 2, function(d) posterior_interval(d)[2])
  )
  win <- if (fit$better == "lower") {
    colMeans(difference < (ctx$rope[1] %||% 0))
  } else {
    colMeans(difference > (ctx$rope[2] %||% 0))
  }
  rows$label <- format_percent(win)
  view <- range(
    apply(difference, 2, stats::quantile, c(0.002, 0.998)), 0, ctx$rope
  )
  curves <- curves[curves$x >= view[1] & curves$x <= view[2], ]
  side <- view[2] + 0.02 * diff(view)
  beats <- paste0(
    "P(", if (fit$better == "lower") "lower" else "higher",
    if (!is.null(ctx$rope)) " by more than the ROPE", ")"
  )
  plot <- ggplot2::ggplot(curves)
  if (!is.null(ctx$rope)) {
    plot <- plot + ggplot2::annotate("rect",
      xmin = ctx$rope[1], xmax = ctx$rope[2], ymin = -Inf, ymax = Inf,
      fill = style$band
    )
  }
  plot +
    ggplot2::geom_vline(
      xintercept = 0, linetype = "22", color = style$muted
    ) +
    ggplot2::geom_ribbon(
      ggplot2::aes(
        x = .data$x, ymin = .data$base, ymax = .data$y, group = .data$arm
      ),
      fill = style$treatment, alpha = 0.5
    ) +
    ggplot2::geom_segment(
      data = rows,
      ggplot2::aes(
        x = .data$lower, xend = .data$upper, y = .data$position - 0.1,
        yend = .data$position - 0.1
      ),
      color = style$ink, linewidth = 1.2
    ) +
    ggplot2::geom_point(
      data = rows, ggplot2::aes(.data$median, .data$position - 0.1),
      shape = 21, size = 3, stroke = 1, fill = style$paper, color = style$ink
    ) +
    ggplot2::geom_text(
      data = rows,
      ggplot2::aes(side, .data$position + 0.12, label = .data$label),
      hjust = 0, size = 3.9, color = style$ink, fontface = "bold"
    ) +
    ggplot2::scale_y_continuous(
      breaks = position, labels = short_name(rows$arm),
      limits = c(0.7, k - 0.2), expand = ggplot2::expansion(0)
    ) +
    ggplot2::coord_cartesian(xlim = view, clip = "off") +
    ggplot2::scale_x_continuous(labels = axis_number) +
    ggplot2::labs(
      title = best_arm_title(fit),
      subtitle = wrap_text(paste0(
        "Posterior of each arm's difference from ", fit$arms$name[1],
        ". Circle: median. ", ink_name(style), " line: 95% ",
        interval_label(long = TRUE), ". At the right: ", beats, ".",
        if (!is.null(ctx$rope)) " Grey band: the ROPE."
      )),
      x = paste0("Difference in ", ctx$outcome, " from ", fit$arms$name[1]),
      y = NULL,
      alt = paste0(
        "Posterior differences of ", k - 1, " arms from ", fit$arms$name[1],
        ". ", best_arm_title(fit), "."
      )
    ) +
    theme_best(style) +
    ggplot2::theme(
      panel.grid.major.y = ggplot2::element_blank(),
      axis.text.y = ggplot2::element_text(
        color = style$ink, size = ggplot2::rel(1.05)
      ),
      plot.margin = ggplot2::margin(8, 48, 8, 8)
    )
}

# Each arm on its own ----------------------------------------------------------

# Name of what the model estimates for each arm.
center_name <- function(fit) {
  switch(fit$family %||% "student",
    student = if (means_only(fit)) "mean" else "center",
    binomial = "rate",
    survival = paste("mean time up to", format(signif(fit$horizon, 4))),
    "mean"
  )
}

draw_centers <- function(ctx) {
  fit <- ctx$fit
  style <- ctx$style
  centers <- arm_centers(fit)
  k <- ncol(centers)
  arms <- colnames(centers)
  position <- rev(seq_len(k))
  curves <- density_rows(centers, position, height = 0.62)
  limits <- apply(centers, 2, posterior_interval)
  rows <- tibble::tibble(
    arm = arms, position = position,
    median = apply(centers, 2, stats::median),
    lower = limits[1, ], upper = limits[2, ]
  )
  view <- range(apply(centers, 2, stats::quantile, c(0.002, 0.998)))
  curves <- curves[curves$x >= view[1] & curves$x <= view[2], ]
  shares <- identical(fit$family, "binomial")
  digits <- choose_digits(centers[, 1], limits[, 1])
  value <- function(v) {
    if (shares) {
      paste0(format_number(100 * v, max(digits - 2, 0)), "%")
    } else {
      format_number(v, digits)
    }
  }
  rows$label <- value(rows$median)
  what <- center_name(fit)
  title <- paste0(
    toupper(substr(what, 1, 1)), substring(what, 2), " of each arm: ",
    paste(rows$label[seq_len(min(k, 4))], collapse = if (k == 2) {
      " and "
    } else {
      list_mark()
    }),
    if (k > 4) paste0(list_mark(), "...")
  )
  ggplot2::ggplot(curves, ggplot2::aes(fill = .data$arm)) +
    ggplot2::geom_vline(
      xintercept = rows$median[1], linetype = "22", color = style$muted
    ) +
    ggplot2::geom_ribbon(
      ggplot2::aes(x = .data$x, ymin = .data$base, ymax = .data$y),
      alpha = 0.5
    ) +
    ggplot2::geom_segment(
      data = rows,
      ggplot2::aes(
        x = .data$lower, xend = .data$upper, y = .data$position - 0.1,
        yend = .data$position - 0.1
      ),
      color = style$ink, linewidth = 1.2
    ) +
    ggplot2::geom_point(
      data = rows, ggplot2::aes(.data$median, .data$position - 0.1),
      shape = 21, size = 3, stroke = 1, fill = style$paper, color = style$ink
    ) +
    ggplot2::scale_fill_manual(values = arm_palette(fit, style)) +
    ggplot2::scale_y_continuous(
      breaks = position, labels = short_name(arms),
      limits = c(0.7, k + 0.8), expand = ggplot2::expansion(0)
    ) +
    ggplot2::scale_x_continuous(labels = if (shares) {
      function(x) paste0(format(100 * x, trim = TRUE), "%")
    } else {
      axis_number
    }) +
    ggplot2::labs(
      title = title,
      subtitle = wrap_text(paste0(
        "Posterior of the ", what, " of each arm. Circle: median. ",
        ink_name(style), " line: 95% ", interval_label(long = TRUE),
        ". Dashed: the median of ", arms[1], ". Two intervals can overlap ",
        "when the difference is clear; read the difference in the effect ",
        "chart."
      )),
      x = outcome_label(fit), y = NULL,
      alt = paste0(title, ". Posterior of each arm in its own row.")
    ) +
    theme_best(style) +
    ggplot2::theme(
      panel.grid.major.y = ggplot2::element_blank(),
      legend.position = "none",
      axis.text.y = ggplot2::element_text(
        color = style$ink, size = ggplot2::rel(1.05)
      )
    )
}

# The groups in rows -----------------------------------------------------------

draw_groups_rows <- function(ctx) {
  data <- compute_groups(ctx)
  style <- ctx$style
  fit <- ctx$fit
  arms <- fit$arms$name
  k <- length(arms)
  row_of <- function(arm) k + 1 - match(arm, arms)
  curves <- data$curves
  curves$base <- row_of(curves$arm)
  curves$top <- curves$base + 0.62 * curves$y / data$top
  observed <- data$observed
  observed$y <- row_of(observed$arm) - 0.13 + with_package_seed(1, {
    stats::runif(nrow(observed), -0.07, 0.07)
  })
  centers <- tibble::tibble(
    arm = arms, position = row_of(arms),
    mu = apply(arm_centers(fit), 2, stats::median)
  )
  ggplot2::ggplot(curves, ggplot2::aes(fill = .data$arm, color = .data$arm)) +
    ggplot2::geom_vline(
      xintercept = centers$mu[1], linetype = "22", color = style$muted
    ) +
    ggplot2::geom_ribbon(
      ggplot2::aes(x = .data$x, ymin = .data$base, ymax = .data$top),
      alpha = 0.4, linewidth = 0.6
    ) +
    ggplot2::geom_point(
      data = observed, ggplot2::aes(.data$value, .data$y),
      size = 0.9, alpha = 0.4, stroke = 0
    ) +
    ggplot2::geom_segment(
      data = centers,
      ggplot2::aes(
        x = .data$mu, xend = .data$mu, y = .data$position - 0.22,
        yend = .data$position + 0.62
      ),
      color = style$ink, linewidth = 0.8
    ) +
    ggplot2::scale_color_manual(values = arm_palette(fit, style)) +
    ggplot2::scale_fill_manual(values = arm_palette(fit, style)) +
    ggplot2::scale_y_continuous(
      breaks = centers$position, labels = short_name(arms)
    ) +
    ggplot2::coord_cartesian(xlim = data$view) +
    ggplot2::scale_x_continuous(labels = axis_number) +
    ggplot2::labs(
      title = best_arm_title(fit),
      subtitle = wrap_text(paste0(
        "Curves: the fitted distribution of each arm. ", ink_name(style),
        " lines: their centers. Dashed: the center of ", arms[1], ".",
        if (nrow(observed) > 0) " Points: the data, one per row.",
        if (data$outside > 0) {
          paste0(
            " ", data$outside,
            if (data$outside == 1) " point is" else " points are",
            " outside the axis."
          )
        },
        if (!is.null(fit$sample) && any(fit$arms$n > 500)) {
          " Up to 500 points per arm are shown."
        },
        adjusted_sentence(fit)
      )),
      x = outcome_label(fit), y = NULL,
      alt = paste0(
        "Fitted distributions of ", k, " arms in rows. ",
        best_arm_title(fit), "."
      )
    ) +
    theme_best(style) +
    ggplot2::theme(
      panel.grid.major.y = ggplot2::element_blank(),
      legend.position = "none",
      axis.text.y = ggplot2::element_text(
        color = style$ink, size = ggplot2::rel(1.05)
      )
    )
}

# Shared control ---------------------------------------------------------------

# The data of every arm above, and below each treatment the posterior of its
# difference from the reference: the shared-control plot of Ho et al. (2019).
draw_shared_control <- function(ctx) {
  fit <- ctx$fit
  style <- ctx$style
  arms <- fit$arms$name
  k <- length(arms)
  centers <- arm_centers(fit)
  medians <- apply(centers, 2, stats::median)
  observed <- fit$sample %||% tibble::tibble(
    arm = character(), value = numeric()
  )
  observed$position <- match(observed$arm, arms) + with_package_seed(2, {
    stats::runif(nrow(observed), -0.28, 0.28)
  })
  quantiles <- fit$quantiles
  view <- range(quantiles$value[quantiles$prob %in% c(0.02, 0.98)], medians)
  view <- view + c(-0.05, 0.05) * diff(view)
  marks <- tibble::tibble(position = seq_len(k), mu = medians)
  across <- ggplot2::scale_x_continuous(
    breaks = seq_len(k),
    labels = paste0(
      short_name(arms), "\nn = ", commas(fit$arms$n)
    ),
    limits = c(0.5, k + 0.5)
  )
  top <- ggplot2::ggplot(
    observed,
    ggplot2::aes(.data$position, .data$value, color = .data$arm)
  ) +
    ggplot2::geom_hline(
      yintercept = medians[[1]], linetype = "22", color = style$muted
    ) +
    ggplot2::geom_point(size = 1, alpha = 0.45, stroke = 0) +
    ggplot2::geom_segment(
      data = marks,
      ggplot2::aes(
        x = .data$position - 0.32, xend = .data$position + 0.32,
        y = .data$mu, yend = .data$mu
      ),
      color = style$ink, linewidth = 1.1, inherit.aes = FALSE
    ) +
    ggplot2::scale_color_manual(values = arm_palette(fit, style)) +
    across +
    ggplot2::coord_cartesian(ylim = view) +
    ggplot2::scale_y_continuous(labels = axis_number) +
    ggplot2::labs(x = NULL, y = outcome_label(fit)) +
    theme_best(style) +
    ggplot2::theme(legend.position = "none")
  difference <- centers[, -1, drop = FALSE] - centers[, 1]
  curves <- density_rows(difference, 1 + seq_len(k - 1), height = 0.38)
  limits <- apply(difference, 2, posterior_interval)
  rows <- tibble::tibble(
    position = 1 + seq_len(k - 1),
    median = apply(difference, 2, stats::median),
    lower = limits[1, ], upper = limits[2, ]
  )
  bottom <- ggplot2::ggplot(curves)
  if (!is.null(ctx$rope)) {
    bottom <- bottom + ggplot2::annotate("rect",
      ymin = ctx$rope[1], ymax = ctx$rope[2], xmin = -Inf, xmax = Inf,
      fill = style$band
    )
  }
  bottom <- bottom +
    ggplot2::geom_hline(
      yintercept = 0, linetype = "22", color = style$muted
    ) +
    ggplot2::geom_ribbon(
      ggplot2::aes(
        y = .data$x, xmin = .data$base, xmax = .data$y, group = .data$arm
      ),
      fill = style$treatment, alpha = 0.45, orientation = "y"
    ) +
    ggplot2::geom_segment(
      data = rows,
      ggplot2::aes(
        x = .data$position, xend = .data$position, y = .data$lower,
        yend = .data$upper
      ),
      color = style$ink, linewidth = 1.1
    ) +
    ggplot2::geom_point(
      data = rows, ggplot2::aes(.data$position, .data$median),
      size = 2.6, color = style$ink
    ) +
    across +
    ggplot2::scale_y_continuous(labels = axis_number) +
    ggplot2::labs(x = NULL, y = paste("Difference from", arms[1])) +
    theme_best(style) +
    ggplot2::theme(axis.text.x = ggplot2::element_blank())
  text <- wrap_labels(list(
    title = best_arm_title(fit),
    subtitle = wrap_text(paste0(
      "Above: the data and the center of each arm. Below: the posterior of ",
      "each difference from ", arms[1], ", with its median and 95% ",
      interval_label(long = TRUE), ".",
      if (!is.null(ctx$rope)) " Grey band: the ROPE.",
      adjusted_sentence(fit)
    ))
  ), style)
  patchwork::wrap_plots(top, bottom, ncol = 1, heights = c(1.5, 1)) +
    patchwork::plot_annotation(
      title = text$title, subtitle = text$subtitle,
      theme = theme_look(style)
    ) &
    ggplot2::labs(alt = paste0(
      "Shared-control estimation plot of ", k, " arms. ",
      best_arm_title(fit), "."
    ))
}

# Overview ---------------------------------------------------------------------

# Bars of the probability that each arm is the best.
draw_best_bars <- function(ctx) {
  fit <- ctx$fit
  style <- ctx$style
  best <- best_arm(fit)
  data <- tibble::tibble(
    arm = factor(fit$arms$name, levels = rev(fit$arms$name)),
    p = best$p_best, label = format_percent(best$p_best)
  )
  ggplot2::ggplot(data, ggplot2::aes(.data$p, .data$arm)) +
    ggplot2::geom_col(
      fill = unname(arm_palette(fit, style)), width = 0.55
    ) +
    ggplot2::geom_text(
      ggplot2::aes(label = .data$label),
      hjust = -0.15, size = 3.6, color = style$ink
    ) +
    ggplot2::scale_x_continuous(
      breaks = NULL, limits = c(0, 1.18), expand = ggplot2::expansion(0)
    ) +
    ggplot2::scale_y_discrete(labels = short_name) +
    ggplot2::labs(
      title = "Probability of being the best", x = NULL, y = NULL
    ) +
    theme_best(style) +
    ggplot2::theme(panel.grid.major.y = ggplot2::element_blank())
}

draw_overview_arms <- function(ctx) {
  style <- ctx$style
  half <- style
  half$width <- if (!is.null(style$width)) style$width / 2
  small_title <- ggplot2::theme(
    plot.title = ggplot2::element_text(size = ggplot2::rel(0.9))
  )
  values <- (ctx$fit$family %||% "student") == "student" &&
    !means_only(ctx$fit)
  bars <- draw_best_bars(ctx) + small_title
  bars$labels <- wrap_labels(bars$labels, half)
  left <- if (values) {
    suppressMessages(draw_groups_rows(ctx)) +
      ggplot2::labs(title = "The groups", subtitle = NULL) + small_title
  } else {
    what <- center_name(ctx$fit)
    draw_centers(ctx) +
      ggplot2::labs(
        title = paste("The", what, "of each arm"), subtitle = NULL
      ) +
      small_title
  }
  left$labels <- wrap_labels(left$labels, half)
  bottom <- patchwork::wrap_plots(left, bars, ncol = 2)
  background <- ggplot2::theme(plot.background = ggplot2::element_rect(
    fill = style$background %||% style$paper, color = NA
  ))
  patchwork::wrap_plots(
    draw_arms(ctx), bottom,
    ncol = 1, heights = c(1.2, 1)
  ) +
    patchwork::plot_annotation(theme = background) &
    ggplot2::labs(alt = paste0(
      "Overview of ", nrow(ctx$fit$arms), " arms. ", best_arm_title(ctx$fit),
      "."
    ))
}

# References ----------------------------------------------------------------
#
# Ho, J., Tumkaya, T., Aryal, S., Choi, H., & Claridge-Chang, A. (2019).
# Moving beyond P values: data analysis with estimation graphics. Nature
# Methods, 16, 565-566. https://doi.org/10.1038/s41592-019-0470-3
