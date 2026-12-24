# Does the prior that the user gave contradict the data?
#
# The prior predictive check of Box (1980) for the estimate of the effect: the
# probability of an estimate at least as far from the middle of the prior as
# ours, over the effects of the prior and the error of the estimate (Evans &
# Moshonov, 2006, study it for conflicts with the prior). best_fit() warns and
# best_check() reports it. A mixture prior gives way by itself and says so with
# its weights, in check_prior_conflict().

#' The smallest of these probabilities over the contrasts of a fit
#'
#' `NULL` for the default priors, which are scaled to the data, and for the
#' families whose prior is on another scale than the difference.
#' @return A list with the Bonferroni probability `p`, the contrast `k` that
#'   gives it, and what the prior and the data say of it.
#' @noRd
prior_conflict <- function(fit) {
  effect <- fit$priors$effect
  mixture <- identical(effect$dist, "mixture")
  other_scale <- fit$family %in% c("lognormal", "hurdle", "survival")
  if (is.null(effect) || mixture || isTRUE(other_scale)) {
    return(NULL)
  }
  prior <- fit_effect_prior(fit)
  contrasts <- seq_len(max(1, nrow(fit$arms) - 1))
  p <- vapply(
    contrasts, function(k) prior_predictive_p(fit, k, prior), numeric(1)
  )
  k <- which.min(p)
  list(
    p = min(1, length(contrasts) * p[k]), k = k, prior = prior,
    data = effect_of_data(fit, k, prior)
  )
}

prior_predictive_p <- function(fit, k, prior = fit_effect_prior(fit)) {
  data <- effect_of_data(fit, k, prior)
  far <- abs(data$estimate - prior$mean)
  prior_tail(prior, far, sqrt(data$variance), data$df)
}

# The effect without its prior: estimate, variance and degrees of freedom. When
# the data hold more information than the prior, the prior is divided out of
# the posterior. When they hold less there is little to divide, and a prior far
# from the data makes the model take a spread so large that the posterior
# repeats the prior. The rows themselves give the estimate then.
effect_of_data <- function(fit, k, prior) {
  draws <- effect_draws(fit, k)
  if (stats::var(draws) < 0.5 * prior$sd^2) {
    return(c(likelihood_from_draws(draws, prior), df = Inf))
  }
  effect_of_rows(fit, k)
}

effect_of_rows <- function(fit, k) {
  one_group <- nrow(fit$arms) == 1
  which_arms <- if (one_group) 1 else c(1, k + 1)
  arms <- fit$arms[which_arms, ]
  each <- switch(fit$family %||% "student",
    # Log odds with half a success and half a failure more, so that an arm
    # without successes has one too.
    binomial = list(
      estimate = log((arms$successes + 0.5) / (arms$n - arms$successes + 0.5)),
      variance = 1 / (arms$successes + 0.5) +
        1 / (arms$n - arms$successes + 0.5),
      df = c(Inf, Inf)
    ),
    # Log rates, whose variance follows from that of the counts by the delta
    # method.
    count = list(
      estimate = log((arms$events + 0.5) / arms$exposure),
      variance = arms$n * arms$variance / (arms$events + 0.5)^2,
      df = arms$n - 1
    ),
    row_centers(fit, which_arms)
  )
  estimate <- if (one_group) {
    each$estimate - arms$reference_value
  } else {
    each$estimate[2] - each$estimate[1]
  }
  variance <- sum(each$variance)
  # Satterthwaite's degrees of freedom, as in the test of Welch (1947).
  list(
    estimate = estimate, variance = variance,
    df = variance^2 / sum(each$variance^2 / each$df)
  )
}

# Centers of the arms and their variances: the mean trimmed by 20% on each side
# with the variance of Yuen (1974) for the t model, and the mean for the normal
# one. Covariates are taken out with the slopes of the fit; the variance is
# that of the raw rows, which is larger.
row_centers <- function(fit, which_arms) {
  normal <- identical(fit$priors$nu$dist, "fixed") &&
    is.infinite(fit$priors$nu$value)
  centers <- lapply(fit$arms$name[which_arms], function(a) {
    trimmed_center(
      fit$points[fit$points$arm == a, ],
      if (normal) 0 else 0.2
    )
  })
  part <- function(name) vapply(centers, `[[`, numeric(1), name)
  list(
    estimate = part("estimate") - covariate_part(fit)[which_arms],
    variance = part("variance"), df = part("df")
  )
}

# `points` has a value, its count and the sum of squares within its bin.
trimmed_center <- function(points, trim) {
  points <- points[order(points$value), ]
  value <- points$value
  weight <- points$weight
  n <- sum(weight)
  cut <- floor(trim * n)
  upto <- cumsum(weight)
  kept <- pmax(0, pmin(upto, n - cut) - pmax(upto - weight, cut))
  left <- n - 2 * cut
  limits <- value[c(which(upto > cut)[1], which(upto >= n - cut)[1])]
  held <- pmin(pmax(value, limits[1]), limits[2])
  middle <- sum(weight * held) / n
  inside <- value >= limits[1] & value <= limits[2]
  squares <- sum(weight * (held - middle)^2) + sum(points$ss[inside])
  list(
    estimate = sum(kept * value) / left,
    variance = squares / (left * (left - 1)), df = left - 1
  )
}

# What the covariates add to the mean of each arm, 0 without them.
covariate_part <- function(fit) {
  means <- fit$covariates$arm_means
  if (is.null(means)) {
    return(rep(0, nrow(fit$arms)))
  }
  centred <- sweep(as.matrix(means), 2, fit$covariates$mean)
  rowSums(covariate_slopes(fit) * centred)
}

# Probability of an estimate at least `far` from the middle of a normal or
# Student-t prior, on either side. The error of the estimate is a t with `df`
# degrees of freedom and scale `se`. The integral runs over that error, in two
# parts that meet where the estimate leaves the prior behind.
prior_tail <- function(prior, far, se, df = Inf) {
  beyond <- if (identical(prior$dist, "student_t")) {
    function(z) stats::pt(z, prior$df, lower.tail = FALSE)
  } else {
    function(z) stats::pnorm(z, lower.tail = FALSE)
  }
  if (!is.finite(se) || se <= 0) {
    return(2 * beyond(far / prior$sd))
  }
  integrand <- function(error) {
    stats::dt(error, df) * beyond((far - se * error) / prior$sd)
  }
  meet <- far / se
  part <- function(from, to) {
    stats::integrate(integrand, from, to, rel.tol = 1e-6)$value
  }
  tail <- tryCatch(
    part(-Inf, 0) + part(0, meet) + part(meet, Inf),
    error = function(e) {
      mean(beyond((far - se * stats::qt(stats::ppoints(4000), df)) / prior$sd))
    }
  )
  min(1, 2 * tail)
}

# "0.02", or "less than 0.0001": the digits of a smaller one say nothing.
prior_conflict_text <- function(p) {
  if (p < 1e-4) {
    return(paste("less than", format(1e-4, scientific = FALSE)))
  }
  number_text(p, 2)
}

#' Warning of best_fit() for a prior that contradicts the data
#' @noRd
warn_prior_conflict <- function(fit) {
  conflict <- prior_conflict(fit)
  if (is.null(conflict) || conflict$p >= defaults$prior_conflict_p) {
    return(invisible())
  }
  scale <- switch(fit$family %||% "student",
    binomial = " in log odds",
    count = " in the log of the rate ratio",
    ""
  )
  label <- contrast_labels(fit)[conflict$k]
  prior <- conflict$prior
  best2_warn(
    c(
      "Your prior and the data contradict each other.",
      "x" = "For {label} the prior expects {number_text(prior$mean)}, give or
             take {number_text(prior$sd)}{scale}. The data alone say
             {number_text(conflict$data$estimate)}.",
      "x" = "An estimate that far has probability
             {prior_conflict_text(conflict$p)} if the prior is right. The
             result is a compromise that neither of them supports.",
      "i" = "Fit without {.code effect} in {.fn best_priors} to see what the
             data say, and look for the mistake: the units of the prior are a
             common one."
    ),
    class = "best2_warning_prior_conflict"
  )
}
