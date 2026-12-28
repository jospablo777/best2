# Groups: fitted t distribution of each arm, with the data below.
# The title states the probability of superiority, because readers judge
# overlap from the distance between curves and underestimate it (Kale et al.,
# 2021).

compute_groups <- function(ctx) {
  fit <- ctx$fit
  draws <- fit$draws
  arms <- fit$arms
  names <- variable_names(nrow(arms))
  parameters <- tibble::tibble(
    arm = arms$name,
    mu = vapply(names$mu, function(v) stats::median(draws[[v]]), numeric(1)),
    sigma = vapply(
      names$sigma, function(v) stats::median(draws[[v]]),
      numeric(1)
    )
  )
  nu <- stats::median(draws$nu)
  quantiles <- fit$quantiles
  view <- range(quantiles$value[quantiles$prob %in% c(0.01, 0.99)])
  view <- view + c(-0.15, 0.15) * diff(view)
  grid <- seq(view[1], view[2], length.out = 500)
  curves <- dplyr::bind_rows(lapply(seq_len(nrow(parameters)), function(k) {
    tibble::tibble(
      arm = parameters$arm[k],
      x = grid,
      y = stats::dt((grid - parameters$mu[k]) / parameters$sigma[k], nu) /
        parameters$sigma[k]
    )
  }))
  observed <- fit$sample %||% tibble::tibble(
    arm = character(),
    value = numeric()
  )
  outside <- sum(observed$value < view[1] | observed$value > view[2])
  top <- max(curves$y)
  observed <- observed[observed$value >= view[1] & observed$value <= view[2], ]
  # Vertical jitter with a fixed seed, so tied values stay visible without
  # changing the user's random stream.
  observed$y <- with_package_seed(1, {
    -0.07 * top * match(observed$arm, arms$name) +
      stats::runif(nrow(observed), -0.025, 0.025) * top
  })
  peaks <- dplyr::slice_max(dplyr::group_by(curves, .data$arm), .data$y,
    n = 1, with_ties = FALSE
  )
  list(
    curves = curves, observed = observed, peaks = dplyr::ungroup(peaks),
    outside = outside, view = view, top = top,
    superiority = stats::median(compare_groups(ctx$draws)$superiority)
  )
}

draw_groups <- function(ctx) {
  data <- compute_groups(ctx)
  style <- ctx$style
  fit <- ctx$fit
  arm_colors <- stats::setNames(
    c(style$reference, style$treatment), fit$arms$name
  )
  title <- superiority_sentence(ctx, data$superiority)
  subtitle <- wrap_text(paste0(
    "Curves: the fitted distribution of each arm, shaded below; the ",
    "darker area is where the two overlap. ",
    if (is.null(fit$sample)) {
      "The fit stores no data to show."
    } else {
      paste0(
        "Points: the data, one per row, spread up and down so they don't ",
        "hide each other."
      )
    },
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
  ))
  ggplot2::ggplot(
    data$curves,
    ggplot2::aes(.data$x, .data$y, color = .data$arm, fill = .data$arm)
  ) +
    ggplot2::geom_area(position = "identity", alpha = 0.18, linewidth = 1) +
    ggplot2::geom_point(
      data = data$observed, ggplot2::aes(x = .data$value, y = .data$y),
      size = 1.1, alpha = 0.45, stroke = 0
    ) +
    ggplot2::geom_text(
      data = data$peaks,
      ggplot2::aes(
        label = short_name(.data$arm),
        x = .data$x + ifelse(.data$arm == ctx$reference, -1, 1) *
          0.02 * diff(data$view),
        y = .data$y * 1.02,
        hjust = ifelse(.data$arm == ctx$reference, 1, 0)
      ),
      size = 4.2, fontface = "bold", vjust = 0
    ) +
    ggplot2::scale_color_manual(values = arm_colors) +
    ggplot2::scale_fill_manual(values = arm_colors) +
    ggplot2::scale_y_continuous(
      breaks = NULL,
      # Room for the names above the peaks, which take more of a low panel.
      expand = ggplot2::expansion(
        c(0.02, if (is.null(ctx$panel_height)) 0.12 else 0.3)
      )
    ) +
    ggplot2::coord_cartesian(xlim = data$view) +
    ggplot2::scale_x_continuous(labels = axis_number) +
    ggplot2::labs(
      title = title,
      subtitle = subtitle,
      x = outcome_label(fit),
      y = NULL,
      alt = paste0(
        "Fitted distributions of ", ctx$reference, " and ", ctx$treatment,
        ". ", title, ". ", chart_title(ctx), "."
      )
    ) +
    theme_best(style) +
    ggplot2::theme(panel.grid.major.y = ggplot2::element_blank())
}

# "A random new value is below a random old value 59% of the time": the side
# follows `better`, so the sentence reads from the treatment's point of view.
superiority_sentence <- function(ctx, superiority, start = "A random ") {
  lower <- ctx$better == "lower"
  paste0(
    start, ctx$treatment, " value is ", if (lower) "below" else "above",
    " a random ", ctx$reference, " value ",
    format_percent(if (lower) 1 - superiority else superiority),
    " of the time"
  )
}
