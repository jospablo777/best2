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

#' The draws of the centers with the covariance of the sandwich
#'
#' @param raw The draws on the standardized scale.
#' @param threshold How many times the variance of the posterior the sandwich
#'   must have, in some direction, for a stretch.
#' @returns `NULL` when the sandwich is no wider than that. Otherwise a list
#'   with the `old` and the `new` draws of the centers, one column per arm, the
#'   `stretch` of the SD of each difference from the reference (of the center,
#'   with one arm), and the Monte Carlo errors of stretch_noise().
#' @noRd
stretch_centers <- function(raw, stan_data, threshold = 1.1) {
  k <- stan_data$K
  draws <- parameter_draws(raw, stan_data)
  products <- score_products(apply(draws, 2, stats::median), stan_data)
  map_of <- function(covariance) {
    stretch_map(covariance, products, seq_len(k), threshold)
  }
  map <- map_of(stats::cov(draws))
  if (is.null(map)) {
    return(NULL)
  }
  old <- draws[, seq_len(k), drop = FALSE]
  middle <- colMeans(old)
  new <- sweep(sweep(old, 2, middle) %*% t(map), 2, middle, "+")
  compared <- if (k == 1) matrix(1) else cbind(-1, diag(k - 1))
  spread <- function(centers) apply(centers %*% t(compared), 2, stats::sd)
  list(
    old = old, new = new, stretch = spread(new) / spread(old),
    noise = stretch_noise(draws, map_of, compared)
  )
}

# The draws of the centers, of the logs of the scales, of log(nu) unless it is
# fixed and of the slopes, in this order.
parameter_draws <- function(raw, stan_data) {
  of_arms <- function(before, after = "]") {
    names <- paste0(before, seq_len(stan_data$K), after)
    do.call(cbind, lapply(names, function(name) raw[[name]]))
  }
  slopes <- lapply(seq_len(stan_data$P), function(p) {
    of_arms("beta[", paste0(",", p, "]"))
  })
  do.call(cbind, c(
    list(of_arms("mu["), log(of_arms("sigma["))),
    if (stan_data$nu_type > 0) list(log(raw[["nu"]])),
    slopes
  ))
}

# The sum over the rows of the products of their scores, with the parameters at
# `middle`. A row has scores for the center, the log of the scale and the slopes
# of its own arm, and for log(nu).
score_products <- function(middle, stan_data) {
  k <- stan_data$K
  slopes <- seq_len(stan_data$P)
  of_nu <- if (stan_data$nu_type > 0) 2 * k + 1
  nu <- if (is.null(of_nu)) stan_data$nu_value else exp(middle[of_nu])
  constant <- digamma((nu + 1) / 2) - digamma(nu / 2) - 1 / nu
  out <- matrix(0, length(middle), length(middle))
  for (j in seq_len(k)) {
    rows <- as.vector(stan_data$arm) == j
    x <- stan_data$X[rows, slopes, drop = FALSE]
    of_slopes <- 2 * k + length(of_nu) + (slopes - 1) * k + j
    sigma <- exp(middle[k + j])
    center <- middle[j] + drop(x %*% middle[of_slopes])
    z <- (as.vector(stan_data$y)[rows] - center) / sigma
    pull <- (nu + 1) * z / (nu + z^2)
    scores <- cbind(
      pull / sigma, pull * z - 1,
      if (!is.null(of_nu)) {
        nu / 2 * (constant + pull * z / nu - log1p(z^2 / nu))
      },
      pull / sigma * x
    )
    here <- c(j, k + j, of_nu, of_slopes)
    out[here, here] <- out[here, here] +
      crossprod(scores * sqrt(as.vector(stan_data$w)[rows]))
  }
  out
}

# The linear map that gives the centers the covariance of the sandwich in the
# directions where it is wider than their own. `NULL` when it is not wider by
# more than `threshold` in any direction.
stretch_map <- function(covariance, products, arms, threshold) {
  to_center <- covariance[, arms, drop = FALSE]
  sandwich <- crossprod(to_center, products %*% to_center)
  posterior_mu <- covariance[arms, arms, drop = FALSE]
  if (!all(is.finite(sandwich)) || any(diag(posterior_mu) <= 0)) {
    return(NULL)
  }
  # Compare the two in the directions where they differ the most.
  root <- t(chol(posterior_mu))
  inverse <- solve(root)
  ratio <- eigen(inverse %*% sandwich %*% t(inverse), symmetric = TRUE)
  if (max(ratio$values) <= threshold) {
    return(NULL)
  }
  root %*% ratio$vectors %*%
    (sqrt(pmax(ratio$values, 1)) * t(ratio$vectors)) %*% inverse
}

#' The Monte Carlo error of the stretch
#'
#' The stretch comes from the covariance of the draws, so the noise of that
#' covariance reaches the variance of a stretched difference about twice: in the
#' draws and in their stretch. The errors that the stretched draws show count it
#' once. Between 40 seeds the variance changed 1.4 to 2.2 times as much as they
#' said. The jackknife over blocks of draws gives the rest.
#' @param map_of Gives the map from the covariance of the draws.
#' @param compared The differences, one per row, as weights of the centers.
#' @returns A list with two Monte Carlo standard errors of the variance of each
#'   difference: `draws`, what the stretch adds to the error that the stretched
#'   draws show, and `extra`, that of the variance it gives to a second run
#'   (sample_student()).
#' @noRd
stretch_noise <- function(draws, map_of, compared, blocks = 20) {
  arms <- seq_len(ncol(compared))
  variances <- function(covariance) {
    rowSums((compared %*% covariance) * compared)
  }
  block <- ceiling(blocks * seq_len(nrow(draws)) / nrow(draws))
  each <- vapply(seq_len(blocks), function(b) {
    covariance <- stats::cov(draws[block != b, , drop = FALSE])
    map <- map_of(covariance) %||% diag(length(arms))
    old <- covariance[arms, arms, drop = FALSE]
    c(variances(old), variances(map %*% old %*% t(map)))
  }, numeric(2 * nrow(compared)))
  old <- each[seq_len(nrow(compared)), , drop = FALSE]
  new <- each[-seq_len(nrow(compared)), , drop = FALSE]
  squared_error <- function(x) {
    (blocks - 1) / blocks * rowSums((x - rowMeans(x))^2)
  }
  added <- squared_error(log(new)) - squared_error(log(old))
  list(
    draws = rowMeans(new) * sqrt(pmax(0, added)),
    extra = sqrt(squared_error(new - old))
  )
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
