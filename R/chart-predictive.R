# Predictive: 100 quantiles of the data per arm as a dotplot, with the tops of
# the dot stacks of 40 posterior predictive distributions drawn over it
# (Saeilynoja et al., 2025, Fig. 15c). Quantile dots show point masses and
# bounds that histograms and kernel densities hide.

compute_predictive <- function(ctx, n_dots = 100, n_curves = 40) {
  fit <- ctx$fit
  arms <- fit$arms
  names <- variable_names(nrow(arms))
  probs <- (seq_len(n_dots) - 0.5) / n_dots
  quantiles <- fit$quantiles
  data_dots <- dplyr::bind_rows(lapply(arms$name, function(a) {
    q <- quantiles[quantiles$arm == a, ]
    tibble::tibble(
      arm = a,
      value = stats::approx(q$prob, q$value, xout = probs)$y
    )
  }))
  view <- central_range(data_dots)
  beyond <- data_dots$value < view[1] | data_dots$value > view[2]
  view <- view + c(-0.05, 0.05) * diff(view)
  width <- diff(view) / 40
  breaks <- seq(view[1] - width, view[2] + width, by = width)
  bin_center <- function(v) {
    breaks[findInterval(v, breaks, all.inside = TRUE)] + width / 2
  }
  data_dots <- data_dots[!beyond, ]
  data_dots$x <- bin_center(data_dots$value)
  data_dots$y <- stats::ave(data_dots$x, data_dots$arm, data_dots$x,
    FUN = seq_along
  )
  draws <- fit$draws
  rows <- round(seq(1, posterior::ndraws(draws), length.out = n_curves))
  tops <- dplyr::bind_rows(lapply(seq_along(arms$name), function(k) {
    mu <- draws[[names$mu[k]]][rows]
    sigma <- draws[[names$sigma[k]]][rows]
    nu <- draws$nu[rows]
    dplyr::bind_rows(lapply(seq_along(rows), function(i) {
      values <- mu[i] + sigma[i] * stats::qt(probs, nu[i])
      column <- bin_center(values[values >= view[1] & values <= view[2]])
      bins <- unique(column)
      heights <- tabulate(match(column, bins), length(bins))
      tibble::tibble(
        arm = arms$name[k], draw = i, x = bins, y = as.numeric(heights)
      )
    }))
  }))
  # Predicted stack height per bin: median and 90% range over the draws,
  # counting bins a draw leaves empty as zero.
  summary <- dplyr::bind_rows(lapply(arms$name, function(a) {
    t <- tops[tops$arm == a, ]
    bins <- sort(unique(c(t$x, data_dots$x[data_dots$arm == a])))
    heights <- vapply(bins, function(b) {
      h <- rep(0, n_curves)
      found <- t[t$x == b, ]
      h[found$draw] <- found$y
      stats::quantile(h, c(0.05, 0.5, 0.95), names = FALSE)
    }, numeric(3))
    tibble::tibble(
      arm = a, x = bins, low = heights[1, ], mid = heights[2, ],
      high = heights[3, ]
    )
  }))
  summary <- summary[summary$high >= 1, ]
  list(
    data = data_dots, predicted = summary, view = view, width = width,
    beyond = sum(beyond)
  )
}

# Range of the values within four interquartile ranges of the quartiles of
# their arm. One extreme value would otherwise squeeze the rest of the data
# into a few columns, where no difference between data and model shows.
central_range <- function(dots, reach = 4) {
  kept <- unlist(lapply(split(dots$value, dots$arm), function(v) {
    quartiles <- stats::quantile(v, c(0.25, 0.75), names = FALSE)
    spread <- diff(quartiles)
    if (spread == 0) {
      return(range(v))
    }
    fences <- quartiles + c(-1, 1) * reach * spread
    range(v[v >= fences[1] & v <= fences[2]])
  }))
  range(kept)
}

draw_predictive <- function(ctx) {
  data <- compute_predictive(ctx)
  style <- ctx$style
  fit <- ctx$fit
  arm_colors <- if (nrow(fit$arms) == 2) {
    stats::setNames(c(style$reference, style$treatment), fit$arms$name)
  } else {
    stats::setNames(rep(style$treatment, nrow(fit$arms)), fit$arms$name)
  }
  height <- max(data$data$y, data$predicted$high)
  ggplot2::ggplot(data$data, ggplot2::aes(.data$x, .data$y)) +
    ggplot2::geom_point(
      ggplot2::aes(fill = .data$arm),
      shape = 21, size = 1.9, color = style$paper, stroke = 0.3
    ) +
    ggplot2::geom_segment(
      data = data$predicted,
      ggplot2::aes(
        x = .data$x + 0.42 * data$width,
        xend = .data$x + 0.42 * data$width,
        y = .data$low, yend = .data$high
      ),
      color = style$ink, alpha = 0.55, linewidth = 0.4, inherit.aes = FALSE
    ) +
    ggplot2::geom_segment(
      data = data$predicted,
      ggplot2::aes(
        x = .data$x - 0.4 * data$width,
        xend = .data$x + 0.4 * data$width,
        y = .data$mid, yend = .data$mid
      ),
      color = style$ink, linewidth = 0.6, inherit.aes = FALSE
    ) +
    ggplot2::facet_wrap(ggplot2::vars(.data$arm),
      ncol = 1,
      labeller = ggplot2::as_labeller(short_name)
    ) +
    ggplot2::scale_fill_manual(values = arm_colors) +
    ggplot2::scale_y_continuous(
      breaks = NULL,
      limits = c(0, height * 1.05)
    ) +
    ggplot2::coord_cartesian(xlim = data$view) +
    ggplot2::scale_x_continuous(labels = axis_number) +
    ggplot2::labs(
      title = "Data and the model's predictions",
      subtitle = wrap_text(paste0(
        "Dots: 100 quantiles of the data. ", ink_name(style),
        " ticks: height the model ",
        "predicts for each column, with lines for its 90% range over 40 ",
        "posterior draws.",
        if (data$beyond > 0) {
          paste0(
            " ", data$beyond,
            if (data$beyond == 1) " dot lies" else " dots lie",
            " beyond the axis."
          )
        },
        adjusted_sentence(fit)
      )),
      x = outcome_label(fit),
      y = NULL,
      alt = paste(
        "Quantile dotplots of the data of each group, with the column heights",
        "predicted by the model and their 90% ranges."
      )
    ) +
    theme_best(style) +
    ggplot2::theme(
      strip.text = ggplot2::element_text(
        face = "bold", hjust = 0,
        size = ggplot2::rel(1.05),
        color = style$ink
      ),
      panel.grid.major.y = ggplot2::element_blank()
    )
}

# References ----------------------------------------------------------------
#
# Saeilynoja, T., Johnson, A. R., Martin, O. A., & Vehtari, A. (2025).
# Recommendations for visual predictive checks in Bayesian workflow. Journal
# of Visualization and Interaction. https://doi.org/10.54337/jovi.v1i1.11478
