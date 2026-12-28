# Charts in the manner of Kruschke (2013): posterior histograms with the 95%
# HDI, comparison value and ROPE lines, and data with posterior predictive
# curves. Deliberate differences, stated in the help: group names instead of
# 1 and 2, sigma labelled "scale", effect size "by scale", difference as
# treatment minus reference. Labels sit outside the bars, so they don't cover
# the intervals as in the figures of the paper.

posterior_panel <- function(x, title, label, comparison = NULL, rope = NULL,
                            point = c("mean", "mode"), style) {
  point <- rlang::arg_match(point)
  hdi <- compute_interval(x, 0.95, "hdi")
  statistic <- if (point == "mode") density_mode(x) else mean(x)
  inner <- x[x >= stats::quantile(x, 0.001) & x <= stats::quantile(x, 0.999)]
  bins <- graphics::hist(inner, breaks = 35, plot = FALSE)
  top <- max(bins$density)
  plot <- ggplot2::ggplot(tibble::tibble(x = inner), ggplot2::aes(.data$x)) +
    ggplot2::geom_histogram(
      ggplot2::aes(y = ggplot2::after_stat(density)),
      breaks = bins$breaks, fill = "skyblue", color = "white", linewidth = 0.3
    ) +
    ggplot2::annotate("segment",
      x = hdi[1], xend = hdi[2], y = 0, yend = 0,
      linewidth = 2, color = "black"
    ) +
    ggplot2::annotate("text",
      x = hdi, y = -0.09 * top,
      label = signif(hdi, 3), size = 3.1,
      hjust = c(0.9, 0.1)
    ) +
    ggplot2::annotate("text",
      x = mean(hdi), y = -0.09 * top,
      label = "95% HDI", size = 3.1
    ) +
    ggplot2::annotate("text",
      x = statistic, y = 1.42 * top, size = 3.5,
      label = paste(point, "=", signif(statistic, 3))
    ) +
    ggplot2::scale_x_continuous(
      labels = axis_number, expand = ggplot2::expansion(0.12)
    ) +
    ggplot2::scale_y_continuous(
      limits = c(-0.16 * top, 1.5 * top),
      expand = ggplot2::expansion(0)
    ) +
    ggplot2::labs(title = title, x = label, y = NULL) +
    theme_kruschke(style)
  if (!is.null(comparison)) {
    below <- 100 * mean(x < comparison)
    plot <- plot +
      ggplot2::annotate("segment",
        x = comparison, xend = comparison, y = 0,
        yend = 1.06 * top, linetype = "dotted",
        color = "darkgreen"
      ) +
      ggplot2::annotate("text",
        x = comparison, y = 1.28 * top,
        color = "darkgreen", size = 3.1,
        label = paste0(
          fixed_text(below, 1), "% < ", format_limit(comparison), " < ",
          fixed_text(100 - below, 1), "%"
        )
      )
  }
  if (!is.null(rope)) {
    inside <- 100 * mean(x >= rope[1] & x <= rope[2])
    plot <- plot +
      ggplot2::annotate("segment",
        x = rope, xend = rope, y = 0,
        yend = 1.06 * top, linetype = "dotted",
        linewidth = 0.8, color = "darkred"
      ) +
      ggplot2::annotate("text",
        x = mean(rope), y = 1.15 * top,
        color = "darkred", size = 3.1,
        label = paste0(fixed_text(inside, 1), "% in ROPE")
      )
  }
  plot
}

density_mode <- function(x) {
  estimate <- stats::density(x)
  estimate$x[which.max(estimate$y)]
}

draw_kruschke_effect <- function(ctx) {
  label <- if (ctx$metric == "difference") {
    if (ctx$one_group) {
      paste0("center - ", ctx$reference)
    } else {
      paste0(ctx$treatment, " - ", ctx$reference)
    }
  } else {
    ctx$axis_label
  }
  title <- if (ctx$metric == "difference") {
    "Difference of centers"
  } else {
    metric_table[[ctx$metric]]$label
  }
  posterior_panel(ctx$value, title, label,
    comparison = ctx$comparison,
    rope = ctx$rope, style = ctx$style
  ) +
    ggplot2::labs(alt = alt_text(ctx, "Kruschke-style posterior histogram"))
}

kruschke_data_panel <- function(ctx, k, n_curves = 30) {
  fit <- ctx$fit
  names <- variable_names(nrow(fit$arms))
  observed <- fit$sample
  arm <- fit$arms$name[k]
  values <- if (is.null(observed)) {
    numeric()
  } else {
    observed$value[observed$arm == arm]
  }
  quantiles <- fit$quantiles
  view <- range(quantiles$value[quantiles$prob %in% c(0.01, 0.99)])
  view <- view + c(-0.1, 0.1) * diff(view)
  grid <- seq(view[1], view[2], length.out = 300)
  rows <- round(seq(1, posterior::ndraws(fit$draws), length.out = n_curves))
  mu <- fit$draws[[names$mu[k]]][rows]
  sigma <- fit$draws[[names$sigma[k]]][rows]
  nu <- fit$draws$nu[rows]
  curves <- dplyr::bind_rows(lapply(seq_along(rows), function(i) {
    tibble::tibble(
      id = i, x = grid,
      y = stats::dt((grid - mu[i]) / sigma[i], nu[i]) / sigma[i]
    )
  }))
  values <- values[values >= view[1] & values <= view[2]]
  plot <- ggplot2::ggplot(curves, ggplot2::aes(.data$x, .data$y))
  if (length(values) > 0) {
    integer_data <- all(values == round(values))
    plot <- plot + ggplot2::geom_histogram(
      data = tibble::tibble(v = values),
      ggplot2::aes(x = .data$v, y = ggplot2::after_stat(density)),
      bins = if (integer_data) NULL else 30,
      binwidth = if (integer_data) max(1, diff(range(values)) %/% 30) else NULL,
      center = if (integer_data) 0 else NULL,
      fill = "red", color = "white", inherit.aes = FALSE
    )
  }
  plot +
    ggplot2::geom_line(ggplot2::aes(group = .data$id),
      color = "skyblue",
      alpha = 0.6
    ) +
    ggplot2::coord_cartesian(xlim = view) +
    ggplot2::scale_x_continuous(labels = axis_number) +
    ggplot2::labs(
      title = paste("Data of", arm, "with posterior predictive"),
      x = outcome_label(fit), y = NULL
    ) +
    theme_kruschke(ctx$style)
}

draw_kruschke_predictive <- function(ctx) {
  panels <- lapply(seq_len(nrow(ctx$fit$arms)), function(k) {
    kruschke_data_panel(ctx, k)
  })
  patchwork::wrap_plots(panels, ncol = 1) &
    ggplot2::labs(alt = paste(
      "Histograms of the data of each group with 30 posterior predictive",
      "curves, in the style of Kruschke (2013)."
    ))
}

draw_kruschke_overview <- function(ctx) {
  fit <- ctx$fit
  draws <- fit$draws
  style <- ctx$style
  a <- fit$arms$name[1]
  b <- fit$arms$name[2]
  scale_diff <- draws$sigma_treatment - draws$sigma_reference
  d_scale <- ctx$draws$difference / pooled_scale(ctx$draws)
  normality <- if (all(is.infinite(draws$nu))) {
    ggplot2::ggplot() +
      ggplot2::annotate("text",
        x = 0, y = 0,
        label = "nu fixed at infinity:\nnormal likelihood"
      ) +
      ggplot2::labs(title = "Normality") +
      ggplot2::theme_void()
  } else {
    posterior_panel(log10(draws$nu), "Normality", "log10(nu)",
      point = "mode",
      style = style
    )
  }
  panels <- list(
    posterior_panel(draws$mu_reference, paste("Center of", a),
      paste0("mu (", a, ")"),
      style = style
    ),
    kruschke_data_panel(ctx, 1),
    posterior_panel(draws$mu_treatment, paste("Center of", b),
      paste0("mu (", b, ")"),
      style = style
    ),
    kruschke_data_panel(ctx, 2),
    posterior_panel(draws$sigma_reference, paste("Scale of", a),
      paste0("sigma (", a, ")"),
      point = "mode", style = style
    ),
    draw_kruschke_effect(ctx),
    posterior_panel(draws$sigma_treatment, paste("Scale of", b),
      paste0("sigma (", b, ")"),
      point = "mode", style = style
    ),
    posterior_panel(scale_diff, "Difference of scales",
      paste0("sigma (", b, ") - sigma (", a, ")"),
      comparison = 0, point = "mode", style = style
    ),
    normality,
    posterior_panel(d_scale, "Effect size (by scale)", "d (scale)",
      comparison = 0, point = "mode", style = style
    )
  )
  patchwork::wrap_plots(panels, ncol = 2) &
    ggplot2::labs(alt = paste(
      "Overview in the style of Kruschke (2013): posterior histograms of the",
      "centers, scales, normality, differences and effect size, with the",
      "data of each group.", chart_title(ctx)
    ))
}

# References ----------------------------------------------------------------
#
# Kruschke, J. K. (2013). Bayesian estimation supersedes the t test. Journal
# of Experimental Psychology: General, 142(2), 573-603.
# https://doi.org/10.1037/a0029146
