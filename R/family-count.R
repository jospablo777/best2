# Counts: the count family of best_fit().
#
# The outcome counts events per unit, such as orders or errors per user,
# optionally over an exposure (sessions, days). Each arm is negative binomial
# with its own rate and dispersion (inst/stan/count.stan): counts per user
# vary more than a Poisson model allows, and a Poisson fit would give
# intervals that are too narrow.
#
# The fit stores each arm's mean count per unit of exposure as its center
# (`mu_*`) and the SD of a count at one unit of exposure,
# sqrt(m + m^2 / phi), as its scale (`sigma_*`), with nu infinite, so the
# difference, lift, decisions and the effect charts work as for the other
# families. The rate ratio is stored as `rate_ratio`, the log rates as
# `log_mu_*` and the dispersions as `phi_*`.
#
# When all the units have the same exposure, the posterior of each rate is
# centered at the arm's total count over its total exposure, whatever the
# shape of the counts. When they don't, unit i weighs
# 1 / (1 + rate e_i / phi) in the rate, and both numbers agree only if the
# rate is the same at every exposure. exposure_rate_test() compares them.
#
# The width of the interval rests on the model's variance. When the counts
# vary more than the negative binomial allows (a few heavy users), that
# interval is too narrow: 83% coverage in validation/count-family.R. The
# draws of each arm's log rate are therefore widened around their mean by
# sqrt(max(1, observed / model variance)), the sandwich variance of the rate
# (Mueller, 2013), and never narrowed. With a prior on the effect chosen by
# the user the rows of the arm weigh less instead, by that ratio, which is the
# magnitude adjustment of Ribatet et al. (2009, sec. 2.1): the draws of a narrow
# prior widened afterwards were wider than the prior (R/center-spread.R).
#
# Counts with covariates are fitted by best_fit() with the linear model of
# the count and a slope per arm (Lin, 2013), not here: see count.stan.

fit_count <- function(data, outcome, group, reference, exposure, rope,
                      better, allocation, priors, sampler, prior_only, seed,
                      call) {
  if (priors$preset != "default") {
    best2_abort(
      c(
        "The {priors$preset} priors are not available for counts.",
        "i" = "Use the default priors; {.arg effect} sets the prior on the
               log rate ratio."
      ),
      class = "best2_error_bad_argument",
      call = call
    )
  }
  y <- check_counts(data[[outcome]], outcome, call = call)
  e <- check_exposure(data, exposure, call = call)
  coded <- code_arms(data[[group]], group, reference, call = call)
  arms <- coded$arms
  index <- coded$index
  if (nrow(arms) > defaults$many_arms) {
    best2_inform(
      "{nrow(arms)} arms: consider pooling the arms in a hierarchical model.",
      class = "best2_message_many_arms"
    )
  }
  allocation <- check_allocation(allocation, arms, call = call)
  srm_p <- check_srm(arms, allocation)
  arms$events <- as.numeric(rowsum(y, index, reorder = TRUE)[, 1])
  arms$exposure <- as.numeric(rowsum(e, index, reorder = TRUE)[, 1])
  # Summaries for the checks of the model's shape (count_shape()).
  arms$variance <- vapply(seq_len(nrow(arms)), function(k) {
    stats::var(y[index == k])
  }, numeric(1))
  arms$zeros <- as.numeric(tabulate(index[y == 0], nbins = nrow(arms)))

  points <- count_points(index, y, log(e))
  stan_data <- count_stan_data(points, arms, priors, prior_only)
  started <- Sys.time()
  stanfit <- run_count(stan_data, sampler, seed)
  ratio <- rep(1, nrow(arms))
  rate_test <- NULL
  if (!prior_only) {
    # The model variance is linear in 1 / phi, so it takes the posterior mean
    # of 1 / phi. The mean of phi, whose posterior is skewed right, would
    # understate it.
    over <- colMeans(1 / as.matrix(stanfit, pars = "phi"))
    ratio <- count_variance_ratio(points, over)
    rate_test <- exposure_rate_test(points, over, arms$name)
    warn_exposure_rate(rate_test, outcome, exposure, group)
  }
  widened <- ratio > 1.1
  widen <- sqrt(pmax(ratio, 1))
  if (!is.null(priors$effect)) {
    widen <- rep(1, nrow(arms))
    if (any(widened)) {
      stan_data <- weigh_arms(stan_data, 1 / pmax(ratio, 1))
      stanfit <- run_count(stan_data, sampler, seed)
    }
  }
  draws <- count_draws(stanfit, nrow(arms), widen,
    points = points, stan_data = stan_data
  )
  if (any(widened)) {
    best2_inform(
      c(
        "Counts in {.val {arms$name[widened]}} vary more than the negative
         binomial allows: observed variance {signif(ratio[widened], 2)}
         times the model's.",
        "i" = "Intervals of the rates use the observed variance, the
               sandwich variance of the rate (M\u00fcller, 2013).
               {.fn best_check} shows the shape of the counts."
      ),
      class = "best2_message_count_widened"
    )
  }
  # Counts with many structural zeros vary less than a negative binomial with
  # the same share of zeros. The interval is then too wide: 1.5 times in
  # validation/stress.R with half of the units always at zero.
  if (!prior_only && all(ratio < 0.7) && min(arms$n) >= 100) {
    best2_inform(
      c(
        "The counts vary less than the negative binomial says, so the
         intervals are about {sprintf('%.1f', 1 / sqrt(mean(ratio)))} times as
         wide as they need to be.",
        "i" = "{.code family = \"mean\"} compares the mean counts with their
               observed spread."
      ),
      class = "best2_message_count_too_wide"
    )
  }
  diagnostics <- diagnose_fit(draws, stanfit, nrow(arms))
  diagnostics$seconds <- diagnostics$seconds %||%
    as.numeric(Sys.time() - started, units = "secs")
  names <- variable_names(nrow(arms))
  fit <- structure(
    list(
      schema = fit_schema,
      family = "count",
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
        covariates = character(), exposure = exposure
      ),
      covariates = list(method = "none"),
      scaling = list(center = 0, scale = 1),
      variance_ratio = stats::setNames(ratio, arms$name),
      rate_test = rate_test,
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
      version = fit_versions(),
      call = call
    ),
    class = "best2_fit"
  )
  warn_diagnostics(fit)
  fit
}

check_counts <- function(y, outcome, call = rlang::caller_env()) {
  if (is.logical(y)) {
    best2_abort(
      c(
        "{.var {outcome}} is logical; counts are whole numbers.",
        "i" = "For conversions use {.code family = \"binomial\"}."
      ),
      class = "best2_error_outcome_type",
      call = call
    )
  }
  check_outcome(y, outcome, call = call)
  y <- as.numeric(y)
  whole <- all(abs(y - round(y)) < 1e-8)
  if (!whole || any(y < 0)) {
    best2_abort(
      c(
        "{.var {outcome}} must hold counts: whole numbers of zero or more.",
        "i" = "For measured outcomes use the default family, or
               {.code family = \"mean\"} to compare means."
      ),
      class = "best2_error_outcome_type",
      call = call
    )
  }
  if (all(y == 0)) {
    best2_abort(
      "{.var {outcome}} is zero in every row; there are no events to model.",
      class = "best2_error_outcome_type",
      call = call
    )
  }
  round(y)
}

check_exposure <- function(data, exposure, call = rlang::caller_env()) {
  if (is.null(exposure)) {
    return(rep(1, nrow(data)))
  }
  e <- data[[exposure]]
  ok <- is.numeric(e) && !anyNA(e) && all(is.finite(e)) && all(e > 0)
  if (!ok) {
    best2_abort(
      c(
        "{.var {exposure}} must be positive numbers without missing values.",
        "i" = "It is the time or number of chances each unit had to
               produce events, such as sessions or days."
      ),
      class = "best2_error_bad_argument",
      call = call
    )
  }
  as.numeric(e)
}

# Rows with the same arm, count and log exposure merged into points with
# weight `w`, sorted by arm.
count_points <- function(index, y, log_exposure) {
  rows <- data.frame(arm = index, y = y, log_exposure = log_exposure)
  points <- dplyr::count(rows, .data$arm, .data$y, .data$log_exposure,
    name = "w"
  )
  points[order(points$arm), , drop = FALSE]
}

# Starting values and scales for the sampler in one arm: the log rate and
# its quasi-Poisson standard error, which carries the overdispersion; the
# scale s of 1 / phi, its standard error near Poisson, sqrt(2 / sum(m^2))
# from the information n m^2 / 2; and the start of z that gives the
# method-of-moments estimate of 1 / phi. With no events the scales are 1.
count_estimates <- function(points, k) {
  p <- points[points$arm == k, , drop = FALSE]
  n <- sum(p$w)
  events <- sum(p$w * p$y)
  if (events == 0) {
    return(list(
      eta = log(0.5 / sum(p$w * exp(p$log_exposure))), eta_step = 1,
      over_scale = 1, over_start = 0
    ))
  }
  rate <- events / sum(p$w * exp(p$log_exposure))
  m <- rate * exp(p$log_exposure)
  dispersion <- max(sum(p$w * (p$y - m)^2 / m) / max(n - 1, 1), 1)
  over <- max(sum(p$w * ((p$y - m)^2 - m)) / sum(p$w * m^2), 0)
  scale <- sqrt(2 / sum(p$w * m^2))
  ratio <- max(over / scale, 0.05)
  list(
    eta = log(rate),
    eta_step = sqrt(dispersion / events),
    over_scale = scale,
    # The inverse of softplus, log(exp(x) - 1), which is x for large x.
    over_start = if (ratio > 30) ratio else log(expm1(ratio))
  )
}

count_stan_data <- function(points, arms, priors, prior_only) {
  k <- nrow(arms)
  effect <- priors$effect %||% prior_normal(0, 1)
  components <- effect_components(effect, 1, 1)
  pooled <- sum(arms$events) / sum(arms$exposure)
  center <- priors$center %||% prior_normal(log(pooled), 2)
  table <- stats::aggregate(
    list(n = points$w),
    list(arm = points$arm, y = points$y),
    sum
  )
  estimates <- lapply(seq_len(k), function(j) count_estimates(points, j))
  field <- function(name) {
    as.array(vapply(estimates, function(e) e[[name]], numeric(1)))
  }
  out <- list(
    K = k,
    N = nrow(points),
    y = points$y,
    w = as.numeric(points$w),
    log_exposure = points$log_exposure,
    start = as.array(match(seq_len(k), points$arm)),
    end = as.array(nrow(points) + 1L - match(seq_len(k), rev(points$arm))),
    T = nrow(table),
    table_y = table$y,
    table_n = as.numeric(table$n),
    table_arm = as.array(table$arm),
    center_mean = center$mean,
    center_sd = center$sd,
    effect_components = length(components),
    effect_mean = pad_components(components, "mean"),
    effect_sd = pad_components(components, "sd"),
    effect_df = pad_components(components, "df"),
    effect_weight = effect$weight %||% 1,
    phi_shape = defaults$count_phi_prior[["shape"]],
    phi_scale = defaults$count_phi_prior[["scale"]],
    prior_only = as.integer(prior_only),
    eta_hat = field("eta"),
    eta_step = field("eta_step"),
    over_scale = field("over_scale")
  )
  attr(out, "over_start") <- field("over_start")
  if (prior_only) {
    # The prior is wide: no rescaling.
    out$eta_hat <- as.array(rep(center$mean, k))
    out$eta_step <- as.array(rep(1, k))
    out$over_scale <- as.array(rep(1, k))
    attr(out, "over_start") <- as.array(rep(0, k))
  }
  distances <- tied_arms(
    out$eta_hat, if (prior_only) Inf else out$eta_step,
    if (!is.null(priors$effect)) stan_effect_prior(out)
  )
  out[names(distances)] <- distances
  out
}

run_count <- function(stan_data, sampler, seed) {
  start <- attr(stan_data, "over_start") %||% as.array(rep(0, stan_data$K))
  init <- list(eta_raw = as.array(rep(0, stan_data$K)), over_raw = start)
  stanfit <- sample_stan(
    "count", stan_data, sampler, seed,
    work = stan_data$N, label = "Fitting the counts",
    pars = c("eta_raw", "over_raw", "overdispersion", "alpha", "psi_free"),
    include = FALSE, init = rep(list(init), sampler$chains)
  )
  if (stanfit@mode != 0L) {
    best2_abort(
      "The sampler could not start for these counts.",
      class = "best2_error_bad_fit"
    )
  }
  stanfit
}

rate_ratio_name <- function(k, j) {
  if (k == 2) "rate_ratio" else paste0("rate_ratio[", j, "]")
}

# The rate of highest likelihood of one arm given its overdispersion `over`,
# 1 / phi, from its points: the root of the score of the log rate,
# sum w_i (y_i - r e_i) with w_i = 1 / (1 + r e_i over). With equal exposures
# it is the total count over the total exposure for any `over`.
count_rate <- function(points, over) {
  e <- exp(points$log_exposure)
  rate <- sum(points$w * points$y) / sum(points$w * e)
  for (i in seq_len(200)) {
    weight <- points$w / (1 + rate * e * over)
    last <- rate
    rate <- sum(weight * points$y) / sum(weight * e)
    if (abs(rate - last) <= 1e-10 * last) break
  }
  rate
}

# Ratio of the sandwich variance of each arm's log rate to the one of the
# model. The score sum w_i (y_i - m_i) of count_rate() has variance
# sum w_i^2 (y_i - m_i)^2 in the data and sum w_i m_i in the model. Without
# the weights the units of large exposure decide the ratio: with a few heavy
# users, sessions that differ much between users and 200 units, coverage was
# 89% without them and 94% with them.
count_variance_ratio <- function(points, over) {
  vapply(seq_along(over), function(k) {
    own <- points[points$arm == k, ]
    m <- count_rate(own, over[k]) * exp(own$log_exposure)
    weight <- 1 / (1 + m * over[k])
    model <- sum(own$w * weight * m)
    if (model <= 0) {
      return(1)
    }
    sum(own$w * weight^2 * (own$y - m)^2) / model
  }, numeric(1))
}

# Does the rate change with the exposure? One row per arm whose units differ
# in exposure: its total count over its total exposure, the rate of the
# model, their ratio and the p-value of the gap between them.
#
# A specification test in the sense of Hausman (1978): both numbers estimate
# the rate when it is the same at every exposure, and they drift apart when
# it isn't. With users who have fewer orders per session the more sessions
# they have, the model puts the rate above the total. The gap is
# sum k_i (y_i - r e_i), with k_i = w_i / sum(w e) - 1 / sum(e). Its standard
# error is the larger of the one of the model and the one of the observed
# residuals, because each fails alone at the 1% level: the first gave 5% to
# 9% of alarms with a few heavy users, and the second 2.6% in skewed counts.
exposure_rate_test <- function(points, over, names) {
  rows <- lapply(seq_along(over), function(k) {
    own <- points[points$arm == k, ]
    e <- exp(own$log_exposure)
    events <- sum(own$w * own$y)
    if (events == 0 || diff(range(e)) == 0) {
      return(NULL)
    }
    total <- events / sum(own$w * e)
    model <- count_rate(own, over[k])
    weight <- 1 / (1 + model * e * over[k])
    part <- weight / sum(own$w * weight * e) - 1 / sum(own$w * e)
    m <- total * e
    error <- sqrt(max(
      sum(own$w * part^2 * (m + m^2 * over[k])),
      sum(own$w * part^2 * (own$y - m)^2)
    ))
    # Poisson counts have no gap, and no error of it.
    z <- if (error > 0) abs(model - total) / error else 0
    tibble::tibble(
      arm = names[k], n = sum(own$w), rate = total, model = model,
      ratio = model / total, p = 2 * stats::pnorm(-z)
    )
  })
  if (all(lengths(rows) == 0)) {
    return(NULL)
  }
  dplyr::bind_rows(rows)
}

# Arms whose rate is off by more than 2% and by more than chance, or NULL
# without a test.
wrong_exposure_rates <- function(test) {
  if (is.null(test)) {
    return(NULL)
  }
  test[test$p < 0.01 & abs(test$ratio - 1) > 0.02, ]
}

warn_exposure_rate <- function(test, outcome, exposure, group) {
  wrong <- wrong_exposure_rates(test)
  if (NROW(wrong) == 0) {
    return(invisible())
  }
  worst <- wrong[which.max(abs(log(wrong$ratio))), ]
  totals <- code_text(rlang::call2(
    "best_ratio", quote(data), !!!rlang::syms(c(outcome, exposure, group))
  ))
  best2_warn(
    c(
      "The rate of {.val {worst$arm}} changes with {.var {exposure}}: it is
       {signif(worst$model, 3)} in the model and {signif(worst$rate, 3)} for
       the total of {.var {outcome}} over the total of {.var {exposure}}.",
      "x" = "The model takes one rate for all the units of an arm, so the
             difference in rates of this fit can be wrong.",
      "i" = "{.code {totals}} compares the totals."
    ),
    class = "best2_warning_exposure_rate"
  )
}

# Draws named as for the other families. `widen` scales the spread of each
# arm's log rate around its mean; the log likelihood and the log prior are
# then recomputed for the widened log rates, so they describe the draws the
# fit holds.
count_draws <- function(stanfit, k, widen = rep(1, k), points = NULL,
                        stan_data = NULL) {
  raw <- posterior::as_draws_df(as.array(stanfit))
  names <- variable_names(k)
  column <- function(name, j) raw[[paste0(name, "[", j, "]")]]
  variables <- list()
  old <- lapply(seq_len(k), function(j) column("eta", j))
  etas <- lapply(seq_len(k), function(j) {
    mean(old[[j]]) + widen[j] * (old[[j]] - mean(old[[j]]))
  })
  rates <- lapply(etas, exp)
  phis <- lapply(seq_len(k), function(j) column("phi", j))
  for (j in seq_len(k)) {
    variables[[names$mu[j]]] <- rates[[j]]
    variables[[names$sigma[j]]] <- sqrt(rates[[j]] + rates[[j]]^2 / phis[[j]])
  }
  for (j in seq_len(k - 1)) {
    variables[[names$difference[j]]] <- rates[[j + 1]] - rates[[1]]
    variables[[rate_ratio_name(k, j)]] <- rates[[j + 1]] / rates[[1]]
  }
  for (j in seq_len(k)) {
    variables[[paste0("log_", names$mu[j])]] <- etas[[j]]
    variables[[paste0("phi", names$suffix[j])]] <- phis[[j]]
  }
  variables$nu <- rep(Inf, nrow(raw))
  variables$lprior <- raw$lprior
  variables$log_lik <- raw$log_lik
  if (any(widen != 1) && !is.null(points)) {
    phis <- lapply(seq_len(k), function(j) column("phi", j))
    variables$log_lik <- raw$log_lik +
      count_mean_terms(points, etas, phis) -
      count_mean_terms(points, old, phis)
    variables$lprior <- raw$lprior +
      count_rate_prior(etas, stan_data) - count_rate_prior(old, stan_data)
  }
  do.call(posterior::draws_df, c(
    variables,
    list(.nchains = posterior::nchains(raw))
  ))
}

# Sum over the points of the log likelihood terms that involve the mean,
# -y log(1 + phi / m) - phi log(1 + m / phi), as in count.stan, for each
# draw of the log rates `etas` and dispersions `phis` (lists by arm).
count_mean_terms <- function(points, etas, phis) {
  out <- 0
  for (j in seq_along(etas)) {
    rows <- points$arm == j
    w <- points$w[rows]
    wy <- w * points$y[rows]
    offset <- points$log_exposure[rows]
    out <- out + vapply(seq_along(etas[[j]]), function(i) {
      log_mean <- etas[[j]][i] + offset
      log_phi <- log(phis[[j]][i])
      -sum(wy * log1p_exp(log_phi - log_mean)) -
        phis[[j]][i] * sum(w * log1p_exp(log_mean - log_phi))
    }, numeric(1))
  }
  out
}

# log(1 + exp(x)) without overflow for large x.
log1p_exp <- function(x) {
  ifelse(x > 0, x + log1p(exp(-x)), log1p(exp(x)))
}

# Log prior density of the terms that involve the log rates: the mean log
# rate and the log rate ratios, as in count.stan.
count_rate_prior <- function(etas, stan_data) {
  eta <- do.call(cbind, etas)
  alpha <- rowMeans(eta)
  out <- stats::dnorm(alpha, stan_data$center_mean, stan_data$center_sd,
    log = TRUE
  )
  parts <- lapply(seq_len(stan_data$effect_components), function(c) {
    list(
      dist = if (is.infinite(stan_data$effect_df[c])) "normal" else "student_t",
      mean = stan_data$effect_mean[c], sd = stan_data$effect_sd[c],
      df = stan_data$effect_df[c]
    )
  })
  effect <- if (length(parts) == 1) {
    parts[[1]]
  } else {
    list(
      dist = "mixture", components = parts,
      weight = stan_data$effect_weight
    )
  }
  for (j in seq_len(ncol(eta))[-1]) {
    out <- out + log_prior_density(effect, eta[, j] - eta[, 1])
  }
  out
}

# Mean count and dispersion of each row of `newdata` for each draw: rows of
# the matrices are draws, columns are data rows.
count_row_parameters <- function(object, newdata, ndraws) {
  at <- prediction_rows(object, newdata, ndraws)
  suffix <- variable_names(nrow(object$arms))$suffix
  exposure <- object$names$exposure
  log_exposure <- if (is.null(exposure)) {
    rep(0, length(at$index))
  } else {
    log(check_exposure(newdata, exposure))
  }
  column <- function(prefix) {
    row_draws(object, paste0(prefix, suffix), at$rows, at$index)
  }
  list(
    mean = exp(sweep(column("log_mu"), 2, log_exposure, "+")),
    phi = column("phi")
  )
}

# Posterior predictive checks of the shape of each arm (Gelman, Meng & Stern,
# 1996), from the summaries kept in the fit. Zeros: the number of zeros is
# Binomial(n, p0) with p0 = (phi / (m + phi))^phi, `zeros_p` is
# P(zeros_rep >= zeros_obs) and `zeros_low_p` is P(zeros_rep <= zeros_obs). Both
# are 1 when there are no zeros and the model expects none. Dispersion: the
# sample variance is close to normal with mean k2 and variance (k4 + 2 k2^2) /
# n, where k2 and k4 are the second and fourth cumulants of the negative
# binomial (k2 = m + m^2 / phi; tests/testthat/test-count.R checks both against
# simulation), and `dispersion_p` is P(var_rep >= var_obs). All average over up
# to 1,000 draws. Fits with exposure are not checked, since the mean of each
# unit differs.
count_shape <- function(fit, max_draws = defaults$superiority_draws) {
  arms <- fit$arms
  if (!is.null(fit$names$exposure) || is.null(arms$variance)) {
    return(NULL)
  }
  draws <- fit$draws
  names <- variable_names(nrow(arms))
  total <- posterior::ndraws(draws)
  rows <- unique(round(seq(1, total, length.out = min(max_draws, total))))
  out <- lapply(seq_len(nrow(arms)), function(k) {
    m <- draws[[names$mu[k]]][rows]
    phi <- draws[[paste0("phi", names$suffix[k])]][rows]
    n <- arms$n[k]
    p0 <- exp(phi * (log(phi) - log(m + phi)))
    zeros_p <- mean(stats::pbinom(arms$zeros[k] - 1, n, p0,
      lower.tail = FALSE
    ))
    zeros_low_p <- mean(stats::pbinom(arms$zeros[k], n, p0))
    q <- m / (m + phi)
    k2 <- m + m^2 / phi
    k4 <- phi * q * (1 + 4 * q + q^2) / (1 - q)^4
    z <- (arms$variance[k] - k2) / sqrt((k4 + 2 * k2^2) / n)
    tibble::tibble(
      arm = arms$name[k],
      zeros_observed = arms$zeros[k] / n,
      zeros_expected = mean(p0),
      zeros_p = zeros_p,
      zeros_low_p = zeros_low_p,
      sd_ratio = sqrt(arms$variance[k] / stats::median(k2)),
      dispersion_p = mean(stats::pnorm(z, lower.tail = FALSE))
    )
  })
  dplyr::bind_rows(out)
}

# The data of the model with rows that weigh `weight` times as much, one weight
# per arm.
weigh_arms <- function(stan_data, weight) {
  arm <- rep(seq_len(stan_data$K), stan_data$end - stan_data$start + 1)
  stan_data$w <- as.array(stan_data$w * weight[arm])
  stan_data$table_n <- as.array(
    stan_data$table_n * weight[stan_data$table_arm]
  )
  stan_data
}

# References ----------------------------------------------------------------
#
# Lin, W. (2013). Agnostic notes on regression adjustments to experimental
# data: Reexamining Freedman's critique. The Annals of Applied Statistics,
# 7(1), 295-318. https://doi.org/10.1214/12-AOAS583
#
# Mueller, U. K. (2013). Risk of Bayesian inference in misspecified models,
# and the sandwich covariance matrix. Econometrica, 81(5), 1805-1849.
# https://doi.org/10.3982/ECTA9097
#
# Ribatet, M., Cooley, D., & Davison, A. C. (2009). Bayesian inference from
# composite likelihoods, with an application to spatial extremes. arXiv.
# https://doi.org/10.48550/arXiv.0911.5357
