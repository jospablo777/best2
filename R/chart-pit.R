# PIT: calibration of the model's predictions. For each row, the probability
# the leave-one-out predictive distribution gives to values at or below the
# observed one (LOO-PIT, by Pareto-smoothed importance sampling; Vehtari et
# al., 2017, 2024). Calibrated predictions give uniform values, so the ECDF of
# the PIT values minus the uniform CDF stays inside a 95% simultaneous band.
# LOO is needed because PIT values of rows used in the fit crowd towards 0.5
# (Saeilynoja et al., 2025, pp. 4-5, 11). Data on a grid of whole numbers or
# fixed decimals get randomized PIT values, since the model is continuous (p.
# 6).

loo_pit <- function(fit, data, ndraws = 1000) {
  parts <- row_parameters(fit, data, ndraws)
  y <- data[[fit$names$outcome]]
  n_draws <- nrow(parts$center)
  y_matrix <- matrix(y, n_draws, length(y), byrow = TRUE)
  gaussian <- all(is.infinite(parts$nu))
  cdf <- function(z) {
    if (gaussian) stats::pnorm(z) else stats::pt(z, df = parts$nu)
  }
  z <- (y_matrix - parts$center) / parts$sigma
  log_lik <- standard_log_density(z, parts$nu) - log(parts$sigma)
  psis <- suppressWarnings(loo::psis(-log_lik, r_eff = 1, cores = loo_cores()))
  weights <- stats::weights(psis, log = FALSE, normalize = TRUE)
  grid <- data_grid(y)
  if (is.na(grid)) {
    pit <- colSums(weights * cdf(z))
  } else {
    offset <- (y_matrix - parts$center) / parts$sigma
    half <- grid / 2 / parts$sigma
    lower <- colSums(weights * cdf(offset - half))
    upper <- colSums(weights * cdf(offset + half))
    pit <- lower + with_package_seed(9, stats::runif(length(y))) *
      (upper - lower)
  }
  list(pit = pmin(pmax(pit, 0), 1), k_hat = loo::pareto_k_values(psis))
}

# Simultaneous band for the ECDF of n uniform values at the points `at`: the
# pointwise level is lowered until 95% of simulated uniform samples stay
# inside at every point: the graphical ECDF test of Saeilynoja et al. (2022),
# which Saeilynoja et al. (2025) use.
pit_band <- function(n, at, n_sims = 1000, level = 0.95) {
  smallest <- with_package_seed(10, vapply(seq_len(n_sims), function(s) {
    counts <- findInterval(at, sort(stats::runif(n)))
    p <- pmin(
      stats::pbinom(counts, n, at),
      1 - stats::pbinom(counts - 1, n, at)
    )
    min(2 * p)
  }, numeric(1)))
  # The smallest p-value is discrete, so take an attained value (type 1):
  # an interpolated level would leave the samples at the next value outside.
  gamma <- stats::quantile(smallest, 1 - level, names = FALSE, type = 1)
  list(
    lower = stats::qbinom(gamma / 2, n, at) / n - at,
    upper = stats::qbinom(1 - gamma / 2, n, at) / n - at
  )
}

compute_pit <- function(ctx) {
  fit <- ctx$fit
  data <- ctx$data
  result <- loo_pit(fit, data)
  values <- observed_values(fit, data)
  at <- seq(0, 1, length.out = 101)[-c(1, 101)]
  table <- dplyr::bind_rows(lapply(fit$arms$name, function(a) {
    pit <- result$pit[values$arm == a]
    n <- length(pit)
    band <- pit_band(n, at)
    difference <- findInterval(at, sort(pit)) / n - at
    tibble::tibble(
      arm = a, at = at, difference = difference,
      lower = band$lower, upper = band$upper,
      outside = difference < band$lower | difference > band$upper
    )
  }))
  table$arm <- factor(table$arm, levels = fit$arms$name)
  list(table = table, k_hat = result$k_hat)
}

draw_pit <- function(ctx) {
  fit <- ctx$fit
  if (is.null(ctx$data)) {
    best2_abort(
      c(
        "Chart {.val pit} needs {.arg data}.",
        "i" = "The fit doesn't keep the raw data. Pass the data used to fit
               it?"
      ),
      class = "best2_error_bad_argument"
    )
  }
  rlang::check_installed("loo", reason = "to compute LOO-PIT values")
  if (any(fit$arms$n > 5000)) {
    best2_abort(
      c(
        "Chart {.val pit} is limited to 5,000 rows per arm.",
        "i" = "It needs every row's likelihood under 1,000 draws. Draw it
               for a random sample of rows: fit the sample and pass it as
               {.arg data}?"
      ),
      class = "best2_error_unsupported"
    )
  }
  data <- compute_pit(ctx)
  table <- data$table
  style <- ctx$style
  off <- unique(as.character(table$arm[table$outside]))
  title <- if (length(off) == 0) {
    if (nrow(fit$arms) == 1) {
      "The model's predictions are calibrated"
    } else {
      "The model's predictions are calibrated in every arm"
    }
  } else {
    paste0("The model mispredicts ", paste(off, collapse = " and "))
  }
  bad_k <- sum(data$k_hat > 0.7)
  subtitle <- paste0(
    "Leave-one-out probability integral transform, as the difference from ",
    "a uniform ECDF. Grey: the 95% simultaneous band; outside it the data ",
    "are not distributed as ",
    "predicted: above it, values are lower than predicted; below it, higher.",
    if (bad_k > 0) {
      paste0(
        " ", bad_k, " rows have Pareto k above ", 0.7, "; their values are ",
        "approximate."
      )
    } else {
      ""
    }
  )
  plot <- ggplot2::ggplot(table, ggplot2::aes(.data$at)) +
    ggplot2::geom_ribbon(
      ggplot2::aes(ymin = .data$lower, ymax = .data$upper),
      fill = style$rope, alpha = 0.25
    ) +
    ggplot2::geom_hline(yintercept = 0, color = style$muted, linewidth = 0.4) +
    ggplot2::geom_line(ggplot2::aes(y = .data$difference),
      color = style$ink,
      linewidth = 0.8
    ) +
    ggplot2::scale_x_continuous(breaks = c(0, 0.5, 1)) +
    ggplot2::labs(
      title = title,
      subtitle = wrap_text(subtitle),
      x = "LOO-PIT value",
      y = "ECDF difference",
      alt = paste(
        "Difference between the ECDF of the leave-one-out PIT values and the",
        "uniform CDF, with a 95% simultaneous band, for each arm.", title
      )
    ) +
    theme_best(style)
  if (nrow(fit$arms) > 1) {
    plot <- plot + ggplot2::facet_wrap(ggplot2::vars(.data$arm))
  }
  plot
}

# References ----------------------------------------------------------------
#
# Saeilynoja, T., Buerkner, P.-C., & Vehtari, A. (2022). Graphical test for
# discrete uniformity and its applications in goodness-of-fit evaluation and
# multiple sample comparison. Statistics and Computing, 32, 32.
# https://doi.org/10.1007/s11222-022-10090-6
#
# Saeilynoja, T., Johnson, A. R., Martin, O. A., & Vehtari, A. (2025).
# Recommendations for visual predictive checks in Bayesian workflow. Journal
# of Visualization and Interaction. https://doi.org/10.54337/jovi.v1i1.11478
#
# Vehtari, A., Gelman, A., & Gabry, J. (2017). Practical Bayesian model
# evaluation using leave-one-out cross-validation and WAIC. Statistics and
# Computing, 27(5), 1413-1432. https://doi.org/10.1007/s11222-016-9696-4
#
# Vehtari, A., Simpson, D., Gelman, A., Yao, Y., & Gabry, J. (2024). Pareto
# smoothed importance sampling. Journal of Machine Learning Research, 25(72),
# 1-58.
