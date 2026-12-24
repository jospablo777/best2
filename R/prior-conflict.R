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
#' `NULL` for the default priors, which are scaled to the data. With few rows
#' the trimmed means of effects_of_rows() leave out too many of them, so the
#' means are compared with the prior too. The probability pays for all the
#' comparisons.
#' @return A list with the Bonferroni probability `p`, the contrast `k` that
#'   gives it, the `prior` and the `estimate` of the data.
#' @noRd
prior_conflict <- function(fit) {
  effect <- fit$priors$effect
  if (is.null(effect) || identical(effect$dist, "mixture")) {
    return(NULL)
  }
  prior <- fit_effect_prior(fit)
  looks <- list(effects_of_data(fit, prior))
  # The trimming leaves out a row from 5 rows on.
  few <- fit$arms$n >= 5 & fit$arms$n < defaults$conflict_rows
  trimmed <- looks[[1]]$rows && !has_slopes(fit) && row_trim(fit) > 0
  if (trimmed && any(few)) {
    looks <- c(looks, list(effects_of_rows(fit, trim = 0)))
  }
  contrasts <- seq_len(max(1, nrow(fit$arms) - 1))
  tails <- lapply(looks, function(data) {
    vapply(contrasts, function(k) {
      far <- abs(data$estimate[k] - prior$mean)
      prior_tail(prior, far, sqrt(data$covariance[k, k]), data$df[k])
    }, numeric(1))
  })
  p <- unlist(tails)
  smallest <- which.min(p)
  k <- (smallest - 1) %% length(contrasts) + 1
  look <- looks[[ceiling(smallest / length(contrasts))]]
  list(
    p = min(1, length(p) * p[smallest]), k = k, prior = prior,
    estimate = look$estimate[k]
  )
}

#' The effect without its prior
#'
#' A default prior is divided out of the posterior of its contrast. One chosen
#' by the user comes out of all the contrasts of the fit at once
#' (effects_of_data()).
#' @returns A list with the `estimate`, its `variance` and its degrees of
#'   freedom, with the `draws` and the `prior` when they give it, and with the
#'   `error` when a second fit does (free_effects()).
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
      df = data$df[k], error = data$error[[k]]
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
#' The priors are divided out of the joint posterior (divide_prior()). A prior
#' chosen by the user can leave too little to divide, and the rows themselves
#' give the effects then (effects_of_rows()), or, with covariates, a second fit
#' (free_effects()).
#' @returns A list with the `estimate` of the columns of effects_draws(), their
#'   `covariance`, their degrees of freedom `df` and whether the `rows` gave
#'   them.
#' @noRd
effects_of_data <- function(fit, prior = fit_effect_prior(fit)) {
  data <- fit$without_prior %||% divide_prior(fit, prior)
  if (is.null(data) && has_slopes(fit)) {
    # Fits of versions before 0.3.2 lack the second fit. Each contrast leaves
    # out its own prior, as it did there.
    each <- apply(effects_draws(fit), 2, likelihood_from_draws, prior)
    variance <- vapply(each, `[[`, numeric(1), "variance")
    data <- list(
      estimate = vapply(each, `[[`, numeric(1), "estimate"),
      covariance = diag(variance, length(each)),
      df = rep(Inf, length(each)), rows = FALSE
    )
  }
  data %||% effects_of_rows(fit)
}

# Did the model estimate slopes together with the centers? Fits of many rows
# take the slopes from least squares, and no prior moves those.
has_slopes <- function(fit) {
  identical(fit$covariates$method, "model")
}

#' The effects without their priors, from the posterior
#'
#' `NULL` when a prior chosen by the user leaves too little to divide:
#'
#' * It says more than the data: in some direction the contrasts have half of
#'   the variance of the prior or more (of the narrowest part of a mixture).
#' * It lies so far from the data that taking it out moves a contrast by more
#'   than 2 posterior SDs. Up to there the result was within 0.3 standard
#'   errors of the one of the default prior, in 540 fits of five kinds of data;
#'   beyond, a model that estimates the spread of the data makes it large to
#'   reach the prior, and the result was off by up to hundreds of them.
#' @returns The list of effects_of_data(), or `NULL`.
#' @noRd
divide_prior <- function(fit, prior = fit_effect_prior(fit)) {
  draws <- effects_draws(fit)
  contrast <- seq_len(ncol(draws)) < max(2, nrow(fit$arms))
  middle <- colMeans(draws)
  spread <- stats::cov(draws)
  widest <- max(eigen(spread[contrast, contrast], TRUE, TRUE)$values)
  parts <- prior_parts(prior)$parts
  narrowest <- min(vapply(parts, `[[`, numeric(1), "sd"))
  if (widest >= 0.5 * narrowest^2) {
    return(NULL)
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
    return(NULL)
  }
  list(
    estimate = unname(data$center), covariance = unname(data$cov),
    df = rep(Inf, length(contrast)), rows = FALSE
  )
}

#' What the model says without the prior of the user, from a second fit
#'
#' The slopes of the covariates follow the centers, so a prior far from the data
#' moves both. With the rows adjusted by the slopes of such a fit, a prior 10
#' standard errors away moved the effect by up to 7 of them in 28 comparisons of
#' real data, and with least squares slopes it was up to 2.5 of them away from
#' the t model. So best_fit() runs the model again with the default prior of the
#' effect, and the fit keeps the result.
#' @param data The data of the fit, with one row per unit.
#' @returns The list of effects_of_data() for the contrasts, with their
#'   `difference` in outcome units and its `difference_variance`, and the
#'   Monte Carlo `error` of the mean and the variance of the effects.
#' @noRd
free_effects <- function(fit, data) {
  priors <- fit$priors
  priors["effect"] <- list(NULL)
  free <- suppressMessages(suppressWarnings(refit_with(fit, data, priors)))
  contrasts <- seq_along(contrast_labels(free))
  prior <- fit_effect_prior(free)
  effects <- lapply(contrasts, function(k) effect_of_data(free, k, prior))
  differences <- lapply(contrasts, function(k) {
    difference_of_data(free, contrast_draws(free, k)$difference, k)
  })
  field <- function(x, name) vapply(x, `[[`, numeric(1), name)
  # The variance of a t is larger than the square of its scale.
  df <- contrast_df(free)
  variance <- field(effects, "variance") / normal_variance(1, df)
  list(
    estimate = field(effects, "estimate"),
    covariance = diag(variance, length(contrasts)), df = df, rows = TRUE,
    difference = field(differences, "estimate"),
    difference_variance = field(differences, "variance"),
    error = lapply(effects, function(data) {
      moments_mcse(data$draws, draws_moments(data$draws))
    })
  )
}

needs_free_fit <- function(fit) {
  !fit$prior_only && !is.null(fit$priors$effect) && has_slopes(fit) &&
    !fitting_again() && is.null(divide_prior(fit))
}

# Is refit_with() running? Its callers read the draws of the difference only, so
# best_fit() leaves out the fit without covariates and the second fit.
fitting_again <- function() {
  isTRUE(getOption("best2.fitting_again"))
}

# Satterthwaite's degrees of freedom of the contrasts of a fit with covariates.
# The slopes take theirs from their arm, or, when the arms share them, from all
# in proportion to the rows.
contrast_df <- function(fit) {
  n <- fit$arms$n
  slopes <- length(fit$covariates$names)
  if (isTRUE(fit$covariates$common)) {
    slopes <- slopes * n / sum(n)
  }
  df <- pmax(1, n - 1 - slopes)
  centers <- variable_names(length(n))$mu
  if (identical(fit$family, "lognormal")) {
    centers <- paste0("log_", centers)
  }
  v <- vapply(centers, function(name) stats::var(fit$draws[[name]]), numeric(1))
  unname((v[1] + v[-1])^2 / (v[1]^2 / df[1] + v[-1]^2 / df[-1]))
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

# effects_of_data() from the rows, without the model. `trim` is the share that
# row_centers() leaves out.
effects_of_rows <- function(fit, trim = row_trim(fit)) {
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
    row_centers(fit, trim)
  )
  # One row per effect and one column per arm: each arm less the reference.
  sides <- if (nrow(arms) == 1) 1 else cbind(-1, diag(nrow(arms) - 1))
  sides <- rbind(sides, if (family != "student") arms$name == arms$name[1])
  estimate <- drop(sides %*% each$estimate)
  if (nrow(arms) == 1) {
    estimate <- estimate - arms$reference_value
  }
  # With covariates the error of the slopes and the sampling of the means of
  # the covariates move the centers.
  shared <- fit$covariates$population %||% matrix(0, nrow(arms), nrow(arms))
  covariance <- sides %*% (diag(each$variance, nrow(arms)) + shared) %*%
    t(sides)
  list(
    estimate = unname(estimate), covariance = covariance,
    # Satterthwaite's degrees of freedom, as in the test of Welch (1947).
    df = diag(covariance)^2 / drop(sides^4 %*% (each$variance^2 / each$df)),
    rows = TRUE
  )
}

# Centers of the arms, their variances and degrees of freedom: the mean trimmed
# by `trim` on each side with the variance of Yuen (1974). The points of a fit
# of many rows with covariates hold the adjusted outcome.
row_centers <- function(fit, trim = row_trim(fit)) {
  points <- fit$points
  dplyr::bind_rows(lapply(fit$arms$name, function(a) {
    trimmed_center(points[points$arm == a, ], trim)
  }))
}

# 20% for the t model, and nothing for the normal one, that of the logs
# included.
row_trim <- function(fit) {
  normal <- identical(fit$priors$nu$dist, "fixed") &&
    is.infinite(fit$priors$nu$value)
  if (normal || isTRUE(fit$family %in% c("lognormal", "hurdle"))) 0 else 0.2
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
             {number_text(conflict$estimate)}.",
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
