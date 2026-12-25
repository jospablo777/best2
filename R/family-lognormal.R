# Skewed positive outcomes: the lognormal and hurdle families of best_fit().
#
# lognormal: log(y) is normal in each arm, with its own center and scale, so
# y has mean exp(mu + sigma^2 / 2) and median exp(mu). The model is fitted on
# log(y) with the machinery of the Student-t family and nu fixed at infinity
# (a t distribution on the log scale has no finite mean on the outcome
# scale). The draws are then turned into means: `mu_*` hold the means of the
# arms and `difference` their difference, in outcome units, so lift,
# decisions and the effect charts speak about means. `sigma_*` hold the SDs on
# the outcome scale, mean * sqrt(exp(sigma^2) - 1). The log-scale parameters
# are kept as `log_mu_*` and `log_sigma_*`, and `ratio_medians` holds
# exp(difference of log centers).
#
# hurdle: outcomes of zero or more, such as revenue per visitor. The share of
# positive values follows the binomial family and the positive values the
# lognormal family; the parts are fitted separately, so the mean per unit is
# rate * mean of the positive values. The draws of the two parts are
# independent, which is right because the two parts of the likelihood share
# no parameter.

fit_lognormal <- function(data, outcome, group, reference, rope, better,
                          allocation, priors, sampler, prior_only, seed,
                          call, covariates = character(),
                          missing_covariate = "error",
                          values = "its data", rows = "rows", kind = "logs") {
  y <- data[[outcome]]
  check_outcome(y, outcome, call = call)
  if (any(y <= 0)) {
    best2_abort(
      c(
        "The lognormal family needs positive values;
         {.var {outcome}} has {sum(y <= 0)} value{?s} of zero or less.",
        "i" = "For outcomes with zeros, such as revenue per visitor, use
               {.code family = \"hurdle\"}."
      ),
      class = "best2_error_outcome_type",
      call = call
    )
  }
  log_fit <- withr::with_options(
    list(best2.outcome_kind = kind),
    fit_log_scale(
      data, outcome, group, reference, allocation,
      priors, sampler, prior_only, seed, covariates, missing_covariate
    )
  )
  fit <- lognormal_fit(log_fit, rope, better, priors, call, data)
  if (!prior_only) {
    fit$mean_test <- lognormal_mean_test(log_fit, data, outcome, group)
    warn_lognormal_mean(fit$mean_test, values)
    inform_lognormal_rows(fit, rows)
  }
  fit
}

# A mean of lognormal values is exp(mu + sigma^2 / 2), so the draws with a large
# sigma have a mean that no row is near. With few rows there are many of them.
inform_lognormal_rows <- function(fit, rows) {
  names <- paste0("log_", variable_names(nrow(fit$arms))$sigma)
  room <- vapply(names, function(name) {
    half <- fit$draws[[name]]^2 / 2
    exp(stats::quantile(half, 0.975, names = FALSE) - stats::median(half))
  }, numeric(1))
  worst <- which.max(room)
  if (room[worst] < defaults$log_spread_room) {
    return(invisible())
  }
  times <- if (room[worst] > 100) "over 100" else signif(room[[worst]], 2)
  best2_inform(
    c(
      "The mean of {.val {fit$arms$name[worst]}} could be {times} times as
       large, only because {fit$arms$n[worst]} {rows} say little about the
       spread of its logs.",
      "i" = "The mean of lognormal values depends on that spread and the median
             doesn't. Compare the medians, with {.field ratio_medians} in the
             draws, or collect more rows?"
    ),
    class = "best2_message_lognormal_rows"
  )
}

# The normal model on log(y), through the Student-t family with nu fixed.
fit_log_scale <- function(data, outcome, group, reference, allocation,
                          priors, sampler, prior_only, seed,
                          covariates = character(),
                          missing_covariate = "error") {
  logged <- data
  logged[[outcome]] <- log(data[[outcome]])
  normal <- priors
  normal$nu <- prior_fixed(Inf)
  suppressMessages(best_fit(
    logged, !!rlang::sym(outcome), !!rlang::sym(group),
    reference = reference, allocation = allocation, priors = normal,
    sampler = sampler, prior_only = prior_only, seed = seed,
    covariates = if (length(covariates) == 0) {
      NULL
    } else {
      tidyselect::all_of(covariates)
    },
    missing_covariate = missing_covariate
  ))
}

#' Average of exp(x' b_k) over the units, for each draw and arm
#'
#' With covariates on the log scale, the mean of arm k over the population
#' of the test is exp(mu_k + sigma_k^2 / 2) times the mean over units of
#' exp(sum_p b_kp (x_ip - xbar_p)): the outcome is averaged over everyone's
#' covariates, not evaluated at their mean, which would give the median
#' unit's mean instead (standardization). Up to 2,000 rows enter the
#' average, drawn with a fixed seed. The average over the population is known
#' up to its sampling error, which population_factors() adds.
#' @noRd
covariate_factor <- function(log_fit, data, k) {
  info <- log_fit$covariates
  if (length(info$names %||% character()) == 0) {
    return(1)
  }
  x <- covariates_for(log_fit, data)
  if (nrow(x) > 2000) {
    rows <- with_package_seed(5, sample.int(nrow(x), 2000))
    x <- x[rows, , drop = FALSE]
  }
  rowMeans(exp(arm_slopes(log_fit, k) %*% t(x)))
}

# The factors of all the arms for the population that the units come from. The
# averages over N units vary between samples with the covariance of their terms
# over N, taken at the median slopes, and the arms share the units.
#
# With a prior chosen by the user the draws hold the moves of the centers, which
# follow that prior. The averages move with them, by the regression of their
# terms on x' b, and only the rest is noise of its own.
population_factors <- function(log_fit, data, factors) {
  x <- covariates_for(log_fit, data)
  lines <- x %*% t(covariate_slopes(log_fit))
  terms <- exp(lines)
  moved <- log_fit$covariates$moved
  noise <- 0
  if (!is.null(moved)) {
    with_lines <- stats::lm.fit(cbind(1, lines), terms)
    # An arm with the slopes of another one has no coefficient.
    follow <- matrix(with_lines$coefficients, ncol = ncol(terms))[-1, ]
    follow[is.na(follow)] <- 0
    noise <- moved %*% follow
    terms <- matrix(with_lines$residuals, ncol = ncol(terms))
  }
  noise <- noise + population_shift(
    stats::cov(terms), nrow(x), length(log_fit$draws$nu)
  )
  lapply(seq_along(factors), function(k) factors[[k]] + noise[, k])
}

# Centers at the sample means of the covariates, as the lognormal means need
# them: population_factors() brings the population in.
sample_centers <- function(fit, k) {
  mu <- fit$draws[[variable_names(nrow(fit$arms))$mu[k]]]
  mu - center_moves(fit)[, k]
}

# Means and SDs on the outcome scale from the log-scale draws.
lognormal_moments <- function(log_mu, log_sigma) {
  mean <- exp(log_mu + log_sigma^2 / 2)
  list(mean = mean, sd = mean * sqrt(expm1(log_sigma^2)))
}

lognormal_fit <- function(log_fit, rope, better, priors, call,
                          data = NULL) {
  k <- nrow(log_fit$arms)
  names <- variable_names(k)
  raw <- log_fit$draws
  variables <- list()
  means <- list()
  adjusted <- !is.null(data) && length(log_fit$covariates$names) > 0
  factors <- lapply(seq_len(k), function(j) {
    if (adjusted) covariate_factor(log_fit, data, j) else 1
  })
  if (adjusted && !log_fit$prior_only) {
    factors <- population_factors(log_fit, data, factors)
  }
  for (j in seq_len(k)) {
    log_mu <- sample_centers(log_fit, j)
    moments <- lognormal_moments(log_mu, raw[[names$sigma[j]]])
    means[[j]] <- moments$mean * factors[[j]]
    variables[[names$mu[j]]] <- means[[j]]
    variables[[names$sigma[j]]] <- moments$sd
    variables[[paste0("log_", names$mu[j])]] <- raw[[names$mu[j]]]
    variables[[paste0("log_", names$sigma[j])]] <- raw[[names$sigma[j]]]
  }
  for (j in seq_len(k - 1)) {
    variables[[names$difference[j]]] <- means[[j + 1]] - means[[1]]
    ratio <- if (k == 2) "ratio_medians" else paste0("ratio_medians[", j, "]")
    variables[[ratio]] <- exp(raw[[names$difference[j]]])
  }
  # Slopes on the log scale, for the predictions.
  for (name in grep("^b_", posterior::variables(raw), value = TRUE)) {
    variables[[name]] <- raw[[name]]
  }
  variables$nu <- rep(Inf, posterior::ndraws(raw))
  variables$lprior <- raw$lprior
  variables$log_lik <- raw$log_lik
  fit <- log_fit
  fit$draws <- do.call(posterior::draws_df, c(
    variables,
    list(.nchains = posterior::nchains(raw))
  ))
  fit$family <- "lognormal"
  # The fit without covariates is on the log scale; leave it out rather than
  # print it in other units.
  fit$unadjusted <- NULL
  fit$priors <- priors
  fit$rope <- rope
  fit$better <- better
  fit$diagnostics <- join_sampler_reports(
    diagnose_fit(fit$draws, NULL, k), list(log_fit)
  )
  fit$call <- call
  fit
}

fit_hurdle <- function(data, outcome, group, reference, rope, better,
                       allocation, priors, sampler, prior_only, seed, call) {
  y <- data[[outcome]]
  check_outcome(y, outcome, call = call)
  if (any(y < 0)) {
    best2_abort(
      "The hurdle family needs values of zero or more.",
      class = "best2_error_outcome_type",
      call = call
    )
  }
  positive_column <- paste0(".", outcome, "_positive")
  marked <- data
  marked[[positive_column]] <- as.numeric(y > 0)
  rate_priors <- best_priors()
  rate_fit <- fit_binomial(
    marked, positive_column, group, reference, NULL, NULL, better,
    allocation, rate_priors, sampler, prior_only, seed, call
  )
  positives <- data[y > 0, , drop = FALSE]
  empty <- setdiff(
    as.character(unique(data[[group]])), as.character(positives[[group]])
  )
  if (length(empty) > 0) {
    best2_abort(
      c(
        "{.val {empty}} {?has/have} no value above zero, so the size of the
         positive values can't be compared.",
        "i" = "Compare the share above zero instead, with
               {.code family = \"binomial\"}?"
      ),
      class = "best2_error_group_levels",
      call = call
    )
  }
  size_fit <- fit_lognormal(
    positives, outcome, group, reference, NULL, better, NULL, priors,
    sampler, prior_only, seed, call,
    values = "its values above zero", rows = "values above zero",
    kind = "logs above zero"
  )
  k <- nrow(rate_fit$arms)
  names <- variable_names(k)
  variables <- list()
  means <- list()
  for (j in seq_len(k)) {
    rate <- rate_fit$draws[[names$mu[j]]]
    positive_mean <- size_fit$draws[[names$mu[j]]]
    log_mu <- size_fit$draws[[paste0("log_", names$mu[j])]]
    log_sigma <- size_fit$draws[[paste0("log_", names$sigma[j])]]
    mean <- rate * positive_mean
    second <- rate * exp(2 * log_mu + 2 * log_sigma^2)
    means[[j]] <- mean
    variables[[names$mu[j]]] <- mean
    variables[[names$sigma[j]]] <- sqrt(pmax(second - mean^2, 0))
    rate_name <- if (k == 2) {
      sub("^mu", "rate", names$mu[j])
    } else {
      paste0("rate[", j, "]")
    }
    variables[[rate_name]] <- rate
    variables[[paste0("positive_", names$mu[j])]] <- positive_mean
    variables[[paste0("log_", names$mu[j])]] <- log_mu
    variables[[paste0("log_", names$sigma[j])]] <- log_sigma
  }
  for (j in seq_len(k - 1)) {
    variables[[names$difference[j]]] <- means[[j + 1]] - means[[1]]
  }
  variables$nu <- rep(Inf, length(means[[1]]))
  variables$lprior <- rate_fit$draws$lprior + size_fit$draws$lprior
  variables$log_lik <- rate_fit$draws$log_lik + size_fit$draws$log_lik
  fit <- size_fit
  fit$draws <- do.call(posterior::draws_df, c(
    variables,
    list(.nchains = posterior::nchains(size_fit$draws))
  ))
  fit$family <- "hurdle"
  fit$parts <- list(rate = rate_fit, positive = size_fit)
  fit$arms <- rate_fit$arms
  fit$arms$positives <- rate_fit$arms$successes
  fit$rope <- rope
  fit$better <- better
  fit$allocation <- rate_fit$allocation
  fit$srm_p <- rate_fit$srm_p
  fit$diagnostics <- join_sampler_reports(
    diagnose_fit(fit$draws, NULL, k), list(rate_fit, size_fit)
  )
  fit$diagnostics$converged <- isTRUE(rate_fit$diagnostics$converged) &&
    isTRUE(size_fit$diagnostics$converged)
  fit$call <- call
  fit
}
