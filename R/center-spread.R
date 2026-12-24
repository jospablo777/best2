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
# fits the log likelihood of each arm is multiplied by the variance of its
# contrast in the model over the one of the sandwich, the magnitude adjustment
# of Ribatet et al. (2009, sec. 2.1), and the model is sampled again. The counts
# of R/family-count.R do the same.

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

#' Samples the t model, with rows that weigh less where a prior chosen by the
#' user needs it
#'
#' The rows of an arm weigh by the ratio of its contrast, and those of the
#' reference by the average of these ratios. With one or two arms the variance
#' of the contrast is then that of the sandwich.
#' @returns A list with the `stanfit`, the `stan_data` behind it and, when the
#'   rows were weighed, `stretch`: how many times wider the interval of each
#'   contrast is than that of the t model, without the prior.
#' @noRd
sample_student <- function(stan_data, priors, sampler, seed, label) {
  stanfit <- run_sampler(stan_data, sampler, seed, label)
  out <- list(stanfit = stanfit, stan_data = stan_data)
  if (is.null(priors$effect) || !takes_stretch(stan_data)) {
    return(out)
  }
  ratio <- contrast_ratios(stanfit, stan_data)
  if (max(ratio) <= 1.1) {
    return(out)
  }
  ratio <- pmax(ratio, 1)
  out$stretch <- sqrt(ratio)
  if (stan_data$K > 1) ratio <- c(mean(ratio), ratio)
  out$stan_data <- weigh_arms(stan_data, 1 / ratio)
  out$stanfit <- run_sampler(out$stan_data, sampler, seed, label)
  out
}

#' Sandwich variance of each contrast over that of the t model, from the rows
#'
#' The work of stretch_centers() for fits whose draws follow a prior on the
#' effect: the information of the rows replaces the covariance of the draws, at
#' the center and scale of highest likelihood of each arm. Only nu, which that
#' prior hardly touches, and the slopes come from the draws. With 500 rows per
#' arm the spread was within 4% of the one of default fits, for eleven pairs of
#' shapes and one group of three.
#' @returns One number per contrast.
#' @noRd
contrast_ratios <- function(stanfit, stan_data) {
  slopes <- if (stan_data$P > 0) "beta"
  draws <- as.matrix(stanfit, pars = c("nu", slopes))
  middle <- apply(draws, 2, stats::median)
  arms <- lapply(seq_len(stan_data$K), function(j) {
    own <- as.vector(stan_data$arm) == j
    y <- as.vector(stan_data$y)[own]
    if (stan_data$P > 0) {
      beta <- middle[paste0("beta[", j, ",", seq_len(stan_data$P), "]")]
      y <- y - drop(stan_data$X[own, , drop = FALSE] %*% beta)
    }
    center_influence(y, as.vector(stan_data$w)[own], middle[["nu"]],
      center = stan_data$m_hat[j], scale = stan_data$s_hat[j]
    )
  })
  sampled_nu <- stan_data$nu_type > 0
  nu_variance <- if (sampled_nu) stats::var(log(draws[, "nu"])) else 0
  # `add` holds 1 for the arm of the contrast and -1 for the reference.
  ratio <- function(arms, add) {
    slope <- sum(add * vapply(arms, `[[`, numeric(1), "slope"))
    parts <- Map(function(arm, sign) {
      by_row <- sign * arm$center + slope * nu_variance * arm$nu
      c(arm$variance, sum(arm$w * by_row^2))
    }, arms, add)
    both <- Reduce(`+`, parts)
    both[2] / (both[1] + slope^2 * nu_variance)
  }
  out <- if (stan_data$K == 1) {
    ratio(arms, 1)
  } else {
    vapply(arms[-1], function(arm) ratio(list(arms[[1]], arm), c(-1, 1)), 0)
  }
  ifelse(is.finite(out), out, 1)
}

#' What the rows of one arm say of its center in the t model
#'
#' `center` and `scale` start the iterations.
#' @returns A list with the weights `w`; the change of the center that each row
#'   brings (`center`) and its `variance` in the model, with nu known; the
#'   `slope` of the center on the log of nu; and the score of each row for the
#'   log of nu (`nu`), with the center and the scale following it.
#' @noRd
center_influence <- function(y, w, nu, center, scale) {
  for (i in seq_len(500)) {
    pull <- w * (nu + 1) / (nu + ((y - center) / scale)^2)
    last <- c(center, scale)
    center <- sum(pull * y) / sum(pull)
    scale <- sqrt(sum(pull * (y - center)^2) / sum(w))
    if (max(abs(c(center, scale) - last)) < 1e-8 * scale) break
  }
  z <- (y - center) / scale
  q <- nu + z^2
  # Scores of the center, the log of the scale and the log of nu.
  score <- cbind((nu + 1) * z / q / scale, (nu + 1) * z^2 / q - 1)
  constant <- digamma((nu + 1) / 2) - digamma(nu / 2) - 1 / nu
  of_nu <- nu / 2 * (constant + (nu + 1) * z^2 / (nu * q) - log1p(z^2 / nu))
  # Minus the second derivatives, summed over the rows.
  both <- 2 * nu * (nu + 1) * z / q^2 / scale
  information <- matrix(c(
    sum(w * (nu + 1) * (nu - z^2) / q^2) / scale^2, sum(w * both),
    sum(w * both), sum(w * both * z * scale)
  ), 2)
  with_nu <- -c(
    sum(w * nu * (z^2 - 1) * z / q^2) / scale,
    sum(w * nu * (z^2 - 1) * z^2 / q^2)
  )
  inverse <- solve(information)
  slopes <- -drop(inverse %*% with_nu)
  list(
    w = w, center = drop(score %*% inverse[, 1]), variance = inverse[1, 1],
    slope = slopes[1], nu = of_nu + drop(score %*% slopes)
  )
}

# The data of a model whose rows weigh `weight` times as much, one per arm.
weigh_arms <- function(stan_data, weight) {
  arm <- rep(seq_len(stan_data$K), stan_data$end - stan_data$start + 1)
  stan_data$w <- as.array(stan_data$w * weight[arm])
  if (!is.null(stan_data$ss)) {
    stan_data$ss <- as.array(stan_data$ss * weight[arm])
    # The model has a faster form for rows that share one weight.
    stan_data$weighted <- if (stan_data$weighted == 0) 2L else 1L
  }
  if (!is.null(stan_data$table_n)) {
    stan_data$table_n <- as.array(
      stan_data$table_n * weight[stan_data$table_arm]
    )
  }
  stan_data
}

# Whether the fit describes single values with a t, with priors of its own.
# The classic priors reproduce BEST, so they keep its posterior.
takes_stretch <- function(stan_data) {
  stan_data$gaussian == 0 && stan_data$prior_only == 0 &&
    stan_data$classic == 0
}

inform_stretch <- function(fit) {
  stretch <- fit$stretch
  names <- names(stretch)
  wide <- stretch > 1.1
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
         centers. The rows weigh less against your prior: without it, the
         interval of {.val {names[wide]}} is {more}% wider than in that model
         (M\u00fcller, 2013)."
      },
      if (isTRUE(gap$outside)) {
        c("i" = "The centers differ by {signif(gap$center, 2)} and the means by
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
