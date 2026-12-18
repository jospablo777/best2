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
                          call) {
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
  log_fit <- fit_log_scale(
    data, outcome, group, reference, allocation,
    priors, sampler, prior_only, seed
  )
  lognormal_fit(log_fit, rope, better, priors, call)
}

# The normal model on log(y), through the Student-t family with nu fixed.
fit_log_scale <- function(data, outcome, group, reference, allocation,
                          priors, sampler, prior_only, seed) {
  logged <- data
  logged[[outcome]] <- log(data[[outcome]])
  normal <- priors
  normal$nu <- prior_fixed(Inf)
  suppressMessages(best_fit(
    logged, !!rlang::sym(outcome), !!rlang::sym(group),
    reference = reference, allocation = allocation, priors = normal,
    sampler = sampler, prior_only = prior_only, seed = seed
  ))
}

# Means and SDs on the outcome scale from the log-scale draws.
lognormal_moments <- function(log_mu, log_sigma) {
  mean <- exp(log_mu + log_sigma^2 / 2)
  list(mean = mean, sd = mean * sqrt(expm1(log_sigma^2)))
}

lognormal_fit <- function(log_fit, rope, better, priors, call) {
  k <- nrow(log_fit$arms)
  names <- variable_names(k)
  raw <- log_fit$draws
  variables <- list()
  means <- list()
  for (j in seq_len(k)) {
    moments <- lognormal_moments(raw[[names$mu[j]]], raw[[names$sigma[j]]])
    means[[j]] <- moments$mean
    variables[[names$mu[j]]] <- moments$mean
    variables[[names$sigma[j]]] <- moments$sd
    variables[[paste0("log_", names$mu[j])]] <- raw[[names$mu[j]]]
    variables[[paste0("log_", names$sigma[j])]] <- raw[[names$sigma[j]]]
  }
  for (j in seq_len(k - 1)) {
    variables[[names$difference[j]]] <- means[[j + 1]] - means[[1]]
    ratio <- if (k == 2) "ratio_medians" else paste0("ratio_medians[", j, "]")
    variables[[ratio]] <- exp(raw[[names$difference[j]]])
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
  fit$priors <- priors
  fit$rope <- rope
  fit$better <- better
  fit$diagnostics <- diagnose_fit(fit$draws, NULL, k)
  fit$diagnostics$divergences <- log_fit$diagnostics$divergences
  fit$diagnostics$seconds <- log_fit$diagnostics$seconds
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
  size_fit <- fit_lognormal(
    positives, outcome, group, reference, NULL, better, NULL, priors,
    sampler, prior_only, seed, call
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
  fit$diagnostics <- diagnose_fit(fit$draws, NULL, k)
  fit$diagnostics$converged <- isTRUE(rate_fit$diagnostics$converged) &&
    isTRUE(size_fit$diagnostics$converged)
  fit$diagnostics$seconds <- (rate_fit$diagnostics$seconds %||% 0) +
    (size_fit$diagnostics$seconds %||% 0)
  fit$call <- call
  fit
}
