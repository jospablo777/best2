# Conversion rates: the binomial family of best_fit().
#
# The outcome is 0/1 or logical per row, or a count of successes per row with
# `trials` giving the number of tries. Each arm reduces to its successes and
# trials, sufficient statistics for the binomial likelihood. The default model
# is the logistic model of Gronau et al. (2021), whose priors make the rates
# of the arms dependent; `best_priors("independent")` gives independent
# Beta(1, 1) priors with direct draws from the Beta posteriors.
#
# One prior differs from theirs. They give the mean log odds a Normal(0, 1),
# centred on a rate of 50%. For rare events that prior sits many SDs from the
# data and pulls the rates up: by 18% with 20 events per arm and a rate of
# 0.1%, with intervals of the difference 10% too wide. Here it is
# centred at the pooled rate with an SD of 2, as for counts, which leaves the
# rates where the data put them (validation/inference-functions.R, `rare`).
#
# The fit stores each arm's rate as its center (`mu_*`) and the Bernoulli SD
# sqrt(p (1 - p)) as its scale (`sigma_*`), with nu infinite, so the
# difference, lift, standardized effects, decisions and the effect charts work
# as for the Student-t family. The log odds ratio is stored as
# `log_odds_ratio`.

fit_binomial <- function(data, outcome, group, reference, trials, rope,
                         better, allocation, priors, sampler, prior_only,
                         seed, call) {
  counts <- binomial_counts(data, outcome, group, reference, trials,
    call = call
  )
  arms <- counts$arms
  if (nrow(arms) > defaults$many_arms) {
    best2_inform(
      "{nrow(arms)} arms: consider pooling the arms in a hierarchical model.",
      class = "best2_message_many_arms"
    )
  }
  allocation <- check_allocation(allocation, arms, call = call)
  srm_p <- check_srm(arms, allocation)
  if (priors$preset == "classic") {
    best2_abort(
      c(
        "The classic priors are for the Student-t model.",
        "i" = "Use the default priors (Gronau et al., 2021) or
               {.code best_priors(\"independent\")} for conversion rates."
      ),
      class = "best2_error_bad_argument",
      call = call
    )
  }
  started <- Sys.time()
  if (priors$preset == "independent") {
    draws <- beta_draws(arms, sampler, seed, prior_only)
    stanfit <- NULL
  } else {
    stan_data <- binomial_stan_data(arms, priors, prior_only)
    stanfit <- run_binomial(stan_data, sampler, seed)
    draws <- binomial_draws(stanfit, nrow(arms))
  }
  diagnostics <- diagnose_fit(draws, stanfit, nrow(arms))
  diagnostics$seconds <- diagnostics$seconds %||%
    as.numeric(Sys.time() - started, units = "secs")
  names <- variable_names(nrow(arms))
  fit <- structure(
    list(
      schema = fit_schema,
      family = "binomial",
      draws = draws,
      arms = arms,
      contrasts = tibble::tibble(
        variable = names$difference,
        treatment = arms$name[-1],
        reference = arms$name[1]
      ),
      points = NULL,
      compression = stats::setNames(rep("counts", nrow(arms)), arms$name),
      sample = NULL,
      quantiles = NULL,
      names = list(
        outcome = outcome, group = group,
        covariates = character(), trials = trials
      ),
      covariates = list(method = "none"),
      scaling = list(center = 0, scale = 1),
      rope = rope,
      better = better,
      allocation = allocation,
      srm_p = srm_p,
      priors = priors,
      sampler = sampler,
      prior_only = prior_only,
      seed = seed,
      diagnostics = diagnostics,
      stanfit = if (isTRUE(sampler$keep_stanfit)) stanfit,
      version = list(
        best2 = as.character(utils::packageVersion("best2")),
        rstan = as.character(utils::packageVersion("rstan")),
        stan = rstan::stan_version(),
        r = paste(R.version$major, R.version$minor, sep = ".")
      ),
      call = call
    ),
    class = "best2_fit"
  )
  warn_diagnostics(fit)
  fit
}

# Successes and trials per arm.
binomial_counts <- function(data, outcome, group, reference, trials,
                            call = rlang::caller_env()) {
  y <- data[[outcome]]
  if (is.logical(y)) {
    y <- as.numeric(y)
  }
  if (!is.numeric(y)) {
    best2_abort(
      c(
        "{.var {outcome}} must be 0/1, logical, or a count of successes.",
        "x" = "It is {.obj_type_friendly {data[[outcome]]}}."
      ),
      class = "best2_error_outcome_type",
      call = call
    )
  }
  if (anyNA(y)) {
    best2_abort(
      c(
        "{.var {outcome}} has {sum(is.na(y))} missing value{?s}.",
        "i" = "Drop or fill them before fitting."
      ),
      class = "best2_error_missing_values",
      call = call
    )
  }
  n <- if (is.null(trials)) rep(1, length(y)) else data[[trials]]
  integer_like <- function(x) all(abs(x - round(x)) < 1e-8)
  if (is.null(trials) && !all(y %in% c(0, 1))) {
    best2_abort(
      c(
        "{.var {outcome}} must be 0 or 1 in every row for conversion rates.",
        "i" = "For counts of successes per row, give the number of tries
               as {.arg trials}."
      ),
      class = "best2_error_outcome_type",
      call = call
    )
  }
  valid_counts <- is.numeric(n) && !anyNA(n) && all(n >= 1) &&
    integer_like(n) && integer_like(y) && all(y >= 0) && all(y <= n)
  if (!is.null(trials) && !isTRUE(valid_counts)) {
    best2_abort(
      c(
        "{.var {trials}} and {.var {outcome}} must be counts with
         0 <= {outcome} <= {trials} and {trials} >= 1.",
        "i" = "Each row gives the successes and the tries of a group of
               units."
      ),
      class = "best2_error_outcome_type",
      call = call
    )
  }
  coded <- code_arms(data[[group]], group, reference,
    minimum = 1,
    call = call
  )
  index <- coded$index
  arms <- coded$arms
  arms$successes <- as.numeric(rowsum(y, index, reorder = TRUE)[, 1])
  arms$n <- as.numeric(rowsum(n, index, reorder = TRUE)[, 1])
  list(arms = arms)
}

# Prior on the mean log odds. Half a success and half a failure more keep it
# finite when every unit did the same.
binomial_center <- function(arms, priors) {
  rate <- (sum(arms$successes) + 0.5) / (sum(arms$n) + 1)
  priors$center %||% prior_normal(stats::qlogis(rate), 2)
}

binomial_stan_data <- function(arms, priors, prior_only) {
  effect <- priors$effect %||% prior_normal(0, 1)
  components <- effect_components(effect, 1, 1)
  center <- binomial_center(arms, priors)
  list(
    K = nrow(arms),
    successes = as.array(as.integer(arms$successes)),
    trials = as.array(as.integer(arms$n)),
    beta_mean = center$mean,
    beta_sd = center$sd,
    effect_components = length(components),
    effect_mean = pad_components(components, "mean"),
    effect_sd = pad_components(components, "sd"),
    effect_df = pad_components(components, "df"),
    effect_weight = effect$weight %||% 1,
    prior_only = as.integer(prior_only)
  )
}

run_binomial <- function(stan_data, sampler, seed) {
  stanfit <- withCallingHandlers(
    rstan::sampling(
      stanmodels$binomial,
      data = stan_data,
      chains = sampler$chains,
      iter = sampler$iter,
      warmup = sampler$warmup,
      cores = 1,
      seed = seed,
      control = list(adapt_delta = sampler$adapt_delta),
      pars = c("psi_free", "psi", "log_odds"),
      include = FALSE,
      refresh = 0,
      show_messages = FALSE
    ),
    warning = function(w) invokeRestart("muffleWarning")
  )
  if (stanfit@mode != 0) {
    best2_abort(
      "The sampler could not start for these counts.",
      class = "best2_error_bad_fit"
    )
  }
  stanfit
}

# Draws named as for the Student-t family: rates as centers, Bernoulli SDs as
# scales, nu infinite; plus the log odds ratios.
binomial_named_draws <- function(p, chains, lprior = NULL, log_lik = NULL) {
  k <- ncol(p)
  names <- variable_names(k)
  variables <- list()
  for (j in seq_len(k)) {
    variables[[names$mu[j]]] <- p[, j]
    variables[[names$sigma[j]]] <- sqrt(p[, j] * (1 - p[, j]))
  }
  logit <- stats::qlogis
  for (j in seq_len(k - 1)) {
    variables[[names$difference[j]]] <- p[, j + 1] - p[, 1]
    variables[[log_odds_name(k, j)]] <- logit(p[, j + 1]) - logit(p[, 1])
  }
  variables$nu <- rep(Inf, nrow(p))
  if (!is.null(lprior)) variables$lprior <- lprior
  if (!is.null(log_lik)) variables$log_lik <- log_lik
  do.call(posterior::draws_df, c(variables, list(.nchains = chains)))
}

log_odds_name <- function(k, j) {
  if (k == 2) "log_odds_ratio" else paste0("log_odds_ratio[", j, "]")
}

binomial_draws <- function(stanfit, k) {
  raw <- posterior::as_draws_df(as.array(stanfit))
  p <- vapply(
    seq_len(k), function(j) raw[[paste0("p[", j, "]")]],
    numeric(nrow(raw))
  )
  binomial_named_draws(
    matrix(p, ncol = k), posterior::nchains(raw),
    lprior = raw$lprior, log_lik = raw$log_lik
  )
}

# Independent Beta(1, 1) priors: exact draws from the Beta posteriors.
beta_draws <- function(arms, sampler, seed, prior_only) {
  n_draws <- sampler$chains * (sampler$iter - sampler$warmup)
  p <- with_package_seed(seed, {
    vapply(seq_len(nrow(arms)), function(j) {
      if (prior_only) {
        stats::rbeta(n_draws, 1, 1)
      } else {
        stats::rbeta(
          n_draws, 1 + arms$successes[j],
          1 + arms$n[j] - arms$successes[j]
        )
      }
    }, numeric(n_draws))
  })
  p <- matrix(p, ncol = nrow(arms))
  log_lik <- numeric(nrow(p))
  for (j in seq_len(nrow(arms))) {
    log_lik <- log_lik + stats::dbinom(arms$successes[j], arms$n[j], p[, j],
      log = TRUE
    )
  }
  binomial_named_draws(p, sampler$chains,
    lprior = rep(0, nrow(p)),
    log_lik = log_lik
  )
}

# References ----------------------------------------------------------------
#
# Gronau, Q. F., Raj K. N., A., & Wagenmakers, E.-J. (2021). Informed Bayesian
# inference for the A/B test. Journal of Statistical Software, 100(17), 1-39.
# https://doi.org/10.18637/jss.v100.i17
