# The spread of the centers of the t model when the data are not a t.
#
# The t model describes each arm with a symmetric curve. With skewed values
# the center is still well defined, but the posterior is too narrow: with
# 300 rows per arm from a gamma distribution with shape 1/2 its 95% interval
# held the difference in centers in 82% of the tests, and with lognormal
# values of log SD 1.5 in 88%. A model that isn't right has a posterior with
# the wrong covariance, H^-1, when the estimate varies between samples with
# H^-1 J H^-1, where J is the covariance of the scores of the rows. Mueller
# (2013) recommends to report a posterior with the second one, the sandwich.
#
# Here H^-1 is the covariance of the draws and J the sum over the rows of the
# squared scores at the posterior median. The draws of the centers are
# stretched around their means until their covariance is the sandwich, in the
# directions where the sandwich is wider. They are never narrowed. With data
# from a normal or a t distribution the two agree and nothing changes; with
# the data above the coverage is 93% to 96% (validation/stress.R).
#
# Stretching afterwards needs a prior that says next to nothing. One chosen by
# the user meets the data inside the model, which takes them for more precise
# than they are, and stretched draws can end up wider than the prior. For those
# fits the t model runs twice (sample_student()). The first run has the default
# prior. The covariance that the stretch adds to its centers becomes an error of
# the centers in the second one, and the prior acts on the effect with that
# error. Rows that weigh less, the magnitude adjustment of Ribatet et al. (2009,
# sec. 2.1), are another way. With few rows they leave too little for nu and
# the scales: for the 8 and 8 rows of treatments C and D of `OrchardSprays`,
# with one outlier, the interval came out 2.5 times as wide with the default
# prior typed by hand.

# `raw` holds the draws on the standardized scale. Returns the stretched
# draws of the centers (one column per arm), or NULL when the sandwich is not
# wider than the posterior by more than 10% in any direction.
stretch_centers <- function(raw, stan_data, threshold = 1.1) {
  k <- stan_data$K
  column <- function(name) raw[[name]]
  arms <- seq_len(k)
  mu <- vapply(
    arms, function(j) column(paste0("mu[", j, "]")),
    numeric(nrow(raw))
  )
  log_sigma <- vapply(arms, function(j) {
    log(column(paste0("sigma[", j, "]")))
  }, numeric(nrow(raw)))
  free_nu <- stan_data$nu_type > 0
  nu <- if (free_nu) column("nu") else rep(stan_data$nu_value, nrow(raw))
  p <- stan_data$P
  slopes <- lapply(seq_len(p), function(l) {
    vapply(
      arms, function(j) column(paste0("beta[", j, ",", l, "]")),
      numeric(nrow(raw))
    )
  })
  draws <- do.call(cbind, c(
    list(mu, log_sigma), if (free_nu) list(log(nu)), slopes
  ))
  covariance <- stats::cov(draws)
  middle <- apply(draws, 2, stats::median)

  # Scores of each row, projected on the directions of the centers.
  arm <- as.vector(stan_data$arm)
  y <- as.vector(stan_data$y)
  v <- stats::median(nu)
  sigma <- exp(middle[k + arm])
  center <- middle[arm]
  first_slope <- 2 * k + free_nu
  for (l in seq_len(p)) {
    slope <- middle[first_slope + (l - 1) * k + arm]
    center <- center + stan_data$X[, l] * slope
  }
  z <- (y - center) / sigma
  pull <- (v + 1) * z / (v + z^2)
  to_center <- covariance[, arms, drop = FALSE]
  score <- pull / sigma * to_center[arm, , drop = FALSE] +
    (pull * z - 1) * to_center[k + arm, , drop = FALSE]
  if (free_nu) {
    constant <- digamma((v + 1) / 2) - digamma(v / 2) - 1 / v
    by_row <- (v + 1) * z^2 / (v * (v + z^2)) - log1p(z^2 / v)
    of_nu <- v / 2 * (constant + by_row)
    score <- score + outer(of_nu, to_center[2 * k + 1, ])
  }
  for (l in seq_len(p)) {
    score <- score + pull / sigma * stan_data$X[, l] *
      to_center[first_slope + (l - 1) * k + arm, , drop = FALSE]
  }
  sandwich <- crossprod(score * sqrt(as.vector(stan_data$w)))

  # Compare the two in the directions where they differ the most.
  posterior_mu <- covariance[arms, arms, drop = FALSE]
  if (!all(is.finite(sandwich)) || any(diag(posterior_mu) <= 0)) {
    return(NULL)
  }
  root <- t(chol(posterior_mu))
  inverse <- solve(root)
  ratio <- eigen(inverse %*% sandwich %*% t(inverse), symmetric = TRUE)
  if (max(ratio$values) <= threshold) {
    return(NULL)
  }
  stretch <- root %*% ratio$vectors %*%
    (sqrt(pmax(ratio$values, 1)) * t(ratio$vectors)) %*% inverse
  middle_mu <- colMeans(mu)
  out <- sweep(sweep(mu, 2, middle_mu) %*% t(stretch), 2, middle_mu, "+")
  list(old = mu, new = out)
}

# The stretched draws with the log likelihood and the log prior that belong to
# them, so the checks that reweight the draws keep working.
apply_stretch <- function(raw, stretched, stan_data) {
  k <- stan_data$K
  raw$log_lik <- raw$log_lik +
    center_log_lik(raw, stretched$new, stan_data) -
    center_log_lik(raw, stretched$old, stan_data)
  raw$lprior <- raw$lprior + center_log_prior(stretched$new, stan_data) -
    center_log_prior(stretched$old, stan_data)
  for (j in seq_len(k)) {
    raw[[paste0("mu[", j, "]")]] <- stretched$new[, j]
  }
  for (j in seq_len(k - 1)) {
    raw[[paste0("delta[", j, "]")]] <- stretched$new[, j + 1] -
      stretched$new[, 1]
  }
  raw
}

# The terms of the log likelihood of student.stan that hold the centers, for
# each draw. Blocks of draws keep the memory small.
center_log_lik <- function(raw, mu, stan_data) {
  nu <- if (stan_data$nu_type > 0) {
    raw[["nu"]]
  } else {
    rep(stan_data$nu_value, nrow(raw))
  }
  out <- numeric(nrow(raw))
  blocks <- split(seq_len(nrow(raw)), ceiling(seq_len(nrow(raw)) / 500))
  for (j in seq_len(stan_data$K)) {
    rows <- stan_data$arm == j
    y <- as.vector(stan_data$y[rows])
    w <- as.vector(stan_data$w[rows])
    ss <- as.vector(stan_data$ss[rows])
    sigma <- raw[[paste0("sigma[", j, "]")]]
    for (i in blocks) {
      center <- matrix(mu[i, j], length(y), length(i), byrow = TRUE)
      if (stan_data$P > 0) {
        slopes <- vapply(seq_len(stan_data$P), function(l) {
          raw[[paste0("beta[", j, ",", l, "]")]][i]
        }, numeric(length(i)))
        center <- center + stan_data$X[rows, , drop = FALSE] %*%
          t(matrix(slopes, nrow = length(i)))
      }
      by_draw <- function(x) rep(x[i], each = length(y))
      q <- 1 + ((y - center) / by_draw(sigma))^2 / by_draw(nu)
      out[i] <- out[i] - (nu[i] + 1) / 2 * colSums(w * log(q))
      if (any(ss > 0)) {
        out[i] <- out[i] - (nu[i] + 1) / (2 * nu[i] * sigma[i]^2) *
          colSums(ss * (2 - q) / q^2)
      }
    }
  }
  out
}

center_log_prior <- function(mu, stan_data) {
  effect <- stan_effect_prior(stan_data)
  if (stan_data$K == 1) {
    return(log_prior_density(effect, mu[, 1]))
  }
  out <- stats::dnorm(mu[, 1], stan_data$prior_mu_mean,
    stan_data$prior_mu_sd,
    log = TRUE
  )
  for (j in seq_len(stan_data$K)[-1]) {
    out <- out + log_prior_density(effect, mu[, j] - mu[, 1])
  }
  out
}

#' Samples the t model
#'
#' Once with the default priors. A prior on the effect chosen by the user needs
#' a first run with the default one: it says what the data say without that
#' prior, and how much error the centers have beyond the posterior.
#' @param labels A name for each run, for the bars of their progress
#'   (run_labels()).
#' @returns A list with the `stanfit`, its `draws` in units of the outcome and,
#'   for a prior chosen by the user, the draws of the first run (`free`).
#' @noRd
sample_student <- function(prepared, priors, prior_only, sampler, seed,
                           labels) {
  run <- function(prepared, priors, label) {
    stan_data <- as_stan_data(prepared, priors, prior_only)
    stanfit <- run_sampler(stan_data, sampler, seed, label)
    draws <- rescale_draws(stanfit, prepared, priors, stan_data)
    list(stanfit = stanfit, draws = draws)
  }
  if (student_runs(priors, prior_only) == 1) {
    return(run(prepared, priors, labels[1]))
  }
  default <- priors
  default["effect"] <- list(NULL)
  free <- run(prepared, default, labels[1])$draws
  prepared$extra <- attr(free, "extra")
  if (prepared$covariates$method == "model") {
    # From the slopes of the t model. Outliers pull those of least squares.
    prepared$covariates$population <- attr(free, "population")
  }
  c(run(prepared, priors, labels[2]), list(free = free))
}

student_runs <- function(priors, prior_only) {
  if (!is.null(priors$effect) && takes_stretch(priors, prior_only)) 2 else 1
}

# "sales", or "sales (1 of 4)" and so on when a fit takes several runs.
run_labels <- function(name, runs) {
  if (runs == 1) {
    return(name)
  }
  paste0(name, " (", seq_len(runs), " of ", runs, ")")
}

# Whether the fit describes single values with a t, with priors of its own.
# The classic priors reproduce BEST, so they keep its posterior.
takes_stretch <- function(priors, prior_only) {
  !prior_only && !identical(priors$nu$value, Inf) &&
    priors$preset != "classic"
}

inform_stretch <- function(fit) {
  stretch <- fit$stretch
  names <- names(stretch)
  wide <- stretch > defaults$stretch_told
  if (!any(wide)) {
    return(invisible())
  }
  # The numbers say it better than a definition of center.
  two <- nrow(fit$arms) == 2 && length(fit$names$covariates) == 0
  gap <- if (two) mean_gap(fit, 1)
  more <- round(100 * (max(stretch) - 1))
  best2_inform(
    c(
      if (is.null(fit$priors$effect)) {
        "The values are skewed, so the t model alone is too sure about the
         centers. The interval of {.val {names[wide]}} was widened by
         {more}%, to the spread the data support (M\u00fcller, 2013)."
      } else {
        "The values are skewed, so the t model alone is too sure about the
         centers. The data count for less against your prior: without it, the
         interval of {.val {names[wide]}} is {more}% wider than in that model
         (M\u00fcller, 2013)."
      },
      if (isTRUE(gap$outside)) {
        c("i" = "{gap$lead} differ by {signif(gap$center, 2)} and the means by
                 {signif(gap$raw, 2)}.")
      },
      "i" = "For means or totals, use {.code family = \"mean\"}."
    ),
    class = "best2_message_centers_widened"
  )
}

# References -------------------------------------------------------------------
#
# Mueller, U. K. (2013). Risk of Bayesian inference in misspecified models, and
# the sandwich covariance matrix. Econometrica, 81(5), 1805-1849.
# https://doi.org/10.3982/ECTA9097
#
# Ribatet, M., Cooley, D., & Davison, A. C. (2009). Bayesian inference from
# composite likelihoods, with an application to spatial extremes. arXiv.
# https://doi.org/10.48550/arXiv.0911.5357
