# Prior predictive: ten data sets simulated from the priors alone, as rows of
# points on the axis of the observed data, with the observed data as the first
# row (Gabry et al., 2019, pp. 393-394). Drawn in R from the priors; no
# sampling. Values beyond 10 times the observed range sit at the edges as
# triangles, and the subtitle gives their share.

# Draws of the centers, scales and nu from the priors, in outcome units.
prior_draws <- function(fit, n) {
  priors <- fit$priors
  center <- fit$scaling$center
  scale <- fit$scaling$scale
  arms <- fit$arms
  k <- nrow(arms)
  if (priors$preset == "classic") {
    mu <- matrix(center + 1000 * scale * stats::rnorm(n * k), n, k)
    sigma <- matrix(scale * stats::runif(n * k, 0.001, 1000), n, k)
  } else {
    effect <- resolve_prior(priors$effect %||% prior_normal(0, scale), scale)
    if (k == 1) {
      mu <- matrix(
        arms$reference_value + draw_prior(effect, n), n, 1
      )
    } else {
      reference <- center + scale * stats::rnorm(n)
      delta <- matrix(draw_prior(effect, n * (k - 1)), n)
      mu <- cbind(reference, reference + delta)
    }
    sigma <- matrix(scale * abs(stats::rnorm(n * k)), n, k)
  }
  list(mu = mu, sigma = sigma, nu = prior_nu_draws(priors$nu, n))
}

# Draws from a normal or Student-t prior.
draw_prior <- function(prior, n) {
  if (prior$dist == "mixture") {
    first <- stats::runif(n) < prior$weight
    out <- numeric(n)
    out[first] <- draw_prior(prior$components[[1]], sum(first))
    out[!first] <- draw_prior(prior$components[[2]], sum(!first))
    return(out)
  }
  if (prior$dist == "student_t") {
    prior$mean + prior$sd * stats::rt(n, prior$df)
  } else {
    stats::rnorm(n, prior$mean, prior$sd)
  }
}

prior_nu_draws <- function(nu, n) {
  switch(nu$dist,
    fixed = rep(nu$value, n),
    exponential = nu$lower + stats::rexp(n, 1 / nu$mean),
    gamma = {
      floor <- stats::pgamma(nu$lower, nu$shape, nu$rate)
      stats::qgamma(stats::runif(n, floor, 1), nu$shape, nu$rate)
    }
  )
}

compute_prior_predictive <- function(ctx, n_sets = 10, per_arm = 100) {
  fit <- ctx$fit
  observed <- observed_values(fit, ctx$data)
  arms <- fit$arms$name
  observed <- dplyr::bind_rows(lapply(arms, function(a) {
    values <- observed$value[observed$arm == a]
    if (length(values) > per_arm) {
      values <- with_package_seed(5, sample(values, per_arm))
    }
    tibble::tibble(arm = a, value = values)
  }))
  draws <- with_package_seed(6, prior_draws(fit, n_sets))
  simulated <- with_package_seed(7, {
    dplyr::bind_rows(lapply(seq_len(n_sets), function(s) {
      dplyr::bind_rows(lapply(seq_along(arms), function(k) {
        noise <- if (is.infinite(draws$nu[s])) {
          stats::rnorm(per_arm)
        } else {
          stats::rt(per_arm, draws$nu[s])
        }
        tibble::tibble(
          set = s, arm = arms[k],
          value = draws$mu[s, k] + draws$sigma[s, k] * noise
        )
      }))
    }))
  })
  observed_range <- range(observed$value)
  middle <- mean(observed_range)
  width <- max(diff(observed_range), fit$scaling$scale)
  window <- middle + c(-5, 5) * width
  outside <- simulated$value < window[1] | simulated$value > window[2]
  rows <- c("Observed", paste("Prior", seq_len(n_sets)))
  points <- dplyr::bind_rows(
    dplyr::mutate(observed, set = 0L),
    simulated
  )
  points$row <- factor(rows[points$set + 1], levels = rev(rows))
  points$arm <- factor(points$arm, levels = arms)
  points$clipped <- points$value < window[1] | points$value > window[2]
  points$shown <- pmin(pmax(points$value, window[1]), window[2])
  list(
    points = points, window = window, share_outside = mean(outside),
    observed_range = observed_range
  )
}

draw_prior_predictive <- function(ctx) {
  data <- compute_prior_predictive(ctx)
  style <- ctx$style
  arms <- ctx$fit$arms$name
  colors <- stats::setNames(
    c(style$reference, rep(style$treatment, length(arms) - 1)),
    arms
  )
  if (length(arms) == 1) {
    colors[] <- style$ink
  }
  share <- data$share_outside
  title <- if (share < 0.05) {
    "The priors expect data on the scale of the observed data"
  } else {
    "The priors allow data far outside the observed range"
  }
  subtitle <- paste0(
    "Ten data sets drawn from the priors alone, below the observed data. ",
    format_percent(share), " of simulated values lie beyond 10 times the ",
    "observed range (triangles at the edges).",
    if (length(ctx$fit$names$covariates) > 0) {
      " Covariates at their mean."
    } else {
      ""
    }
  )
  points <- data$points
  ggplot2::ggplot(points, ggplot2::aes(.data$shown, .data$row)) +
    ggplot2::annotate(
      "rect",
      xmin = data$observed_range[1], xmax = data$observed_range[2],
      ymin = -Inf, ymax = Inf, fill = style$rope, alpha = 0.12
    ) +
    ggplot2::geom_point(
      ggplot2::aes(color = .data$arm, shape = .data$clipped),
      position = ggplot2::position_jitter(width = 0, height = 0.18, seed = 1),
      size = 1.3, alpha = 0.6
    ) +
    ggplot2::scale_color_manual(values = colors, name = NULL) +
    ggplot2::scale_shape_manual(
      values = c(`FALSE` = 16, `TRUE` = 17),
      guide = "none"
    ) +
    ggplot2::scale_x_continuous(limits = data$window) +
    ggplot2::labs(
      title = title,
      subtitle = wrap_text(subtitle),
      x = paste(ctx$outcome, "(shaded: observed range)"),
      y = NULL,
      alt = paste(
        "Observed values of", ctx$outcome, "and ten data sets simulated from",
        "the priors.", format_percent(share), "of simulated values lie",
        "beyond 10 times the observed range."
      )
    ) +
    theme_best(style) +
    ggplot2::theme(
      legend.position = if (length(arms) == 2) "top" else "none",
      legend.justification = "left",
      panel.grid.major.y = ggplot2::element_blank()
    )
}

# References ----------------------------------------------------------------
#
# Gabry, J., Simpson, D., Vehtari, A., Betancourt, M., & Gelman, A. (2019).
# Visualization in Bayesian workflow. Journal of the Royal Statistical
# Society: Series A, 182(2), 389-402. https://doi.org/10.1111/rssa.12378
