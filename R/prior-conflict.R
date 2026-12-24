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
#' `NULL` for the default priors, which are scaled to the data.
#' @return A list with the Bonferroni probability `p`, the contrast `k` that
#'   gives it, and what the prior and the data say of it.
#' @noRd
prior_conflict <- function(fit) {
  effect <- fit$priors$effect
  if (is.null(effect) || identical(effect$dist, "mixture")) {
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

#' The effect without its prior
#'
#' A default prior is divided out of the posterior of its contrast. One chosen
#' by the user comes out of all the contrasts of the fit at once
#' (effects_of_data()).
#' @returns A list with the `estimate`, its `variance` and its degrees of
#'   freedom, and with the `draws` and the `prior` when they give it.
#' @noRd
effect_of_data <- function(fit, k, prior) {
  draws <- effect_draws(fit, k)
  if (is.null(fit$priors$effect)) {
    data <- likelihood_from_draws(draws, prior)
    return(c(data, list(df = Inf, draws = draws, prior = prior)))
  }
  data <- effects_of_data(fit, prior)
  c(
    list(
      estimate = data$estimate[k], variance = data$covariance[k, k],
      df = data$df[k]
    ),
    if (!data$rows) list(draws = draws, prior = prior)
  )
}

#' The effects of all the contrasts without their priors
#'
#' Every contrast has the prior and all of them share the reference, so the
#' prior of one reaches the others. With ten arms and a prior 2 standard errors
#' wide whose middle lies 3 of them away from the data, taking out only the
#' prior of one contrast leaves its estimate 1.4 standard errors off.
#'
#' The priors are divided out of the joint posterior. A prior chosen by the user
#' can leave too little to divide, and the rows themselves give the effects
#' then:
#'
#' * It says more than the data: in some direction the contrasts have half of
#'   the variance of the prior or more (of the narrowest part of a mixture).
#' * It lies so far from the data that taking it out moves a contrast by more
#'   than 2 posterior SDs. Up to there the result was within 0.3 standard
#'   errors of the one of the default prior, in 540 fits of five kinds of data;
#'   beyond, a model that estimates the spread of the data makes it large to
#'   reach the prior, and the result was off by up to hundreds of them.
#' @returns A list with the `estimate` of the columns of effects_draws(), their
#'   `covariance`, their degrees of freedom `df` and whether the `rows` gave
#'   them.
#' @noRd
effects_of_data <- function(fit, prior = fit_effect_prior(fit)) {
  draws <- effects_draws(fit)
  contrast <- seq_len(ncol(draws)) < max(2, nrow(fit$arms))
  middle <- colMeans(draws)
  spread <- stats::cov(draws)
  widest <- max(eigen(spread[contrast, contrast], TRUE, TRUE)$values)
  parts <- prior_parts(prior)$parts
  narrowest <- min(vapply(parts, `[[`, numeric(1), "sd"))
  if (widest >= 0.5 * narrowest^2) {
    return(effects_of_rows(fit))
  }
  data <- if (identical(prior$dist, "normal")) {
    # Precisions subtract. The reference has no prior of the effect.
    of_prior <- contrast / prior$sd^2
    covariance <- solve(solve(spread) - diag(of_prior, length(contrast)))
    from_data <- solve(spread, middle) - of_prior * prior$mean
    list(center = drop(covariance %*% from_data), cov = covariance)
  } else {
    log_prior <- log_prior_density(prior, draws[, contrast, drop = FALSE])
    log_weight <- -rowSums(as.matrix(log_prior))
    weight <- exp(log_weight - max(log_weight))
    stats::cov.wt(draws, weight / sum(weight), method = "ML")
  }
  moved <- abs(data$center - middle)[contrast]
  if (any(moved > 2 * sqrt(diag(spread)[contrast]))) {
    return(effects_of_rows(fit))
  }
  list(
    estimate = unname(data$center), covariance = unname(data$cov),
    df = rep(Inf, length(contrast)), rows = FALSE
  )
}

# Draws of the effect of each contrast on the scale of its prior. When the
# outcome has another scale a last column holds the center of the reference on
# the one of the prior: its log odds, log rate or mean of the logs.
effects_draws <- function(fit) {
  contrasts <- seq_len(max(1, nrow(fit$arms) - 1))
  effects <- vapply(
    contrasts, function(k) as.numeric(effect_draws(fit, k)),
    numeric(posterior::ndraws(fit$draws))
  )
  name <- variable_names(nrow(fit$arms))$mu[1]
  cbind(effects, switch(fit$family %||% "student",
    student = NULL,
    binomial = stats::qlogis(fit$draws[[name]]),
    as.numeric(fit$draws[[paste0("log_", name)]])
  ))
}

# effects_of_data() from the rows, without the model.
effects_of_rows <- function(fit) {
  arms <- fit$arms
  family <- fit$family %||% "student"
  each <- switch(family,
    # Log odds with half a success and half a failure more, so that an arm
    # without successes has one too.
    binomial = list(
      estimate = log((arms$successes + 0.5) / (arms$n - arms$successes + 0.5)),
      variance = 1 / (arms$successes + 0.5) +
        1 / (arms$n - arms$successes + 0.5),
      df = rep(Inf, nrow(arms))
    ),
    # Log rates, whose variance follows from that of the counts by the delta
    # method.
    count = list(
      estimate = log((arms$events + 0.5) / arms$exposure),
      variance = arms$n * arms$variance / (arms$events + 0.5)^2,
      df = arms$n - 1
    ),
    row_centers(fit)
  )
  # One row per effect and one column per arm: each arm less the reference.
  sides <- if (nrow(arms) == 1) 1 else cbind(-1, diag(nrow(arms) - 1))
  sides <- rbind(sides, if (family != "student") arms$name == arms$name[1])
  estimate <- drop(sides %*% each$estimate)
  if (nrow(arms) == 1) {
    estimate <- estimate - arms$reference_value
  }
  # With covariates the arms share the sampling of their means, which moves
  # each center along its slopes.
  shared <- fit$covariates$population %||% matrix(0, nrow(arms), nrow(arms))
  covariance <- sides %*% (diag(each$variance, nrow(arms)) + shared) %*%
    t(sides)
  list(
    estimate = estimate, covariance = covariance,
    # Satterthwaite's degrees of freedom, as in the test of Welch (1947).
    df = diag(covariance)^2 / drop(sides^4 %*% (each$variance^2 / each$df)),
    rows = TRUE
  )
}

# Centers of the arms, their variances and degrees of freedom: the mean trimmed
# by 20% on each side with the variance of Yuen (1974) for the t model, and the
# mean for the normal one, that of the logs included. Fits with covariates carry
# those of the adjusted outcome.
row_centers <- function(fit, points = fit$points) {
  if (!is.null(fit$covariates$centers)) {
    return(fit$covariates$centers)
  }
  normal <- identical(fit$priors$nu$dist, "fixed") &&
    is.infinite(fit$priors$nu$value)
  normal <- normal || isTRUE(fit$family %in% c("lognormal", "hurdle"))
  dplyr::bind_rows(lapply(fit$arms$name, function(a) {
    trimmed_center(points[points$arm == a, ], if (normal) 0 else 0.2)
  }))
}

# The same of the adjusted values of each row. The slopes take degrees of
# freedom from their arm, or, when the arms share them, from all in proportion
# to the rows.
adjusted_centers <- function(fit, values) {
  centers <- row_centers(fit, tibble::add_column(values, weight = 1, ss = 0))
  n <- fit$arms$n
  slopes <- length(fit$covariates$names)
  if (isTRUE(fit$covariates$common)) {
    slopes <- slopes * n / sum(n)
  }
  centers$variance <- centers$variance * (n - 1) / pmax(1, n - 1 - slopes)
  centers$df <- pmax(1, centers$df - slopes)
  centers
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
    lognormal = ,
    hurdle = " in the difference of the logs",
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
