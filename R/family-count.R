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
  draws <- count_draws(stanfit, nrow(arms))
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
               {.code family = \"lognormal\"} or {.code \"hurdle\"} for
               skewed ones."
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

# Starting value and step for the sampler in one arm: the log rate and its
# quasi-Poisson standard error, which carries the overdispersion, and a
# method-of-moments estimate of 1 / sqrt(phi). With no events in an arm the
# steps are 1.
count_estimates <- function(points, k) {
  p <- points[points$arm == k, , drop = FALSE]
  n <- sum(p$w)
  events <- sum(p$w * p$y)
  if (events == 0) {
    return(list(
      eta = log(0.5 / sum(p$w * exp(p$log_exposure))), eta_step = 1,
      log_kappa = 0, log_kappa_step = 1
    ))
  }
  rate <- events / sum(p$w * exp(p$log_exposure))
  m <- rate * exp(p$log_exposure)
  dispersion <- max(sum(p$w * (p$y - m)^2 / m) / max(n - 1, 1), 1)
  kappa <- sqrt(max(sum(p$w * ((p$y - m)^2 - m)) / sum(p$w * m^2), 0))
  list(
    eta = log(rate),
    eta_step = sqrt(dispersion / events),
    log_kappa = log(max(kappa, 0.1)),
    log_kappa_step = if (kappa < 0.1) 1 else min(1, max(0.01, 2 / sqrt(n)))
  )
}

count_stan_data <- function(points, arms, priors, prior_only) {
  k <- nrow(arms)
  effect <- priors$effect %||% prior_normal(0, 1)
  components <- effect_components(effect, 1)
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
    log_kappa_hat = field("log_kappa"),
    log_kappa_step = field("log_kappa_step")
  )
  if (prior_only) {
    # The prior is wide: no rescaling.
    out$eta_hat <- as.array(rep(center$mean, k))
    out$eta_step <- as.array(rep(1, k))
    out$log_kappa_hat <- as.array(rep(0, k))
    out$log_kappa_step <- as.array(rep(1, k))
  }
  out
}

run_count <- function(stan_data, sampler, seed) {
  inits <- function() {
    list(
      eta_raw = as.array(rep(0, stan_data$K)),
      log_kappa_raw = as.array(rep(0, stan_data$K))
    )
  }
  stanfit <- withCallingHandlers(
    rstan::sampling(
      stanmodels$count,
      data = stan_data,
      chains = sampler$chains,
      iter = sampler$iter,
      warmup = sampler$warmup,
      cores = resolve_cores(sampler, stan_data$N),
      seed = seed,
      init = inits,
      pars = c("eta_raw", "log_kappa_raw", "alpha", "psi_free"),
      include = FALSE,
      control = list(adapt_delta = sampler$adapt_delta),
      refresh = 0,
      show_messages = FALSE
    ),
    warning = function(cnd) {
      message <- conditionMessage(cnd)
      pattern <- paste(
        "divergent|Bulk Effective|Tail Effective|R-hat|pairs\\(\\)",
        "maximum treedepth|BFMI",
        sep = "|"
      )
      if (grepl(pattern, message)) {
        rlang::cnd_muffle(cnd)
      }
    }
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

count_draws <- function(stanfit, k) {
  raw <- posterior::as_draws_df(as.array(stanfit))
  names <- variable_names(k)
  column <- function(name, j) raw[[paste0(name, "[", j, "]")]]
  variables <- list()
  rates <- lapply(seq_len(k), function(j) column("rate", j))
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
    variables[[paste0("log_", names$mu[j])]] <- column("eta", j)
    variables[[paste0("phi", names$suffix[j])]] <- phis[[j]]
  }
  variables$nu <- rep(Inf, nrow(raw))
  variables$lprior <- raw$lprior
  variables$log_lik <- raw$log_lik
  do.call(posterior::draws_df, c(
    variables,
    list(.nchains = posterior::nchains(raw))
  ))
}

# Mean count and dispersion of each row of `newdata` for each draw: rows of
# the matrices are draws, columns are data rows.
count_row_parameters <- function(object, newdata, ndraws) {
  draws <- object$draws
  total <- posterior::ndraws(draws)
  rows <- if (is.null(ndraws)) {
    seq_len(total)
  } else {
    check_count(ndraws, "ndraws")
    round(seq(1, total, length.out = min(ndraws, total)))
  }
  arms <- object$arms
  names <- variable_names(nrow(arms))
  exposure <- object$names$exposure
  if (is.null(newdata)) {
    if (!is.null(exposure)) {
      best2_abort(
        "{.arg newdata} is required for a fit with exposure.",
        class = "best2_error_bad_argument"
      )
    }
    index <- rep(arms$arm, arms$n)
    log_exposure <- rep(0, length(index))
  } else {
    check_data_frame(newdata)
    index <- match(as.character(newdata[[object$names$group]]), arms$name)
    if (anyNA(index)) {
      best2_abort(
        c(
          "{.arg newdata} has arms the fit doesn't know.",
          "i" = "Known arms: {.val {arms$name}}."
        ),
        class = "best2_error_bad_argument"
      )
    }
    log_exposure <- if (is.null(exposure)) {
      rep(0, length(index))
    } else {
      log(check_exposure(newdata, exposure))
    }
  }
  size <- as.numeric(length(rows)) * length(index)
  if (size > 1e8) {
    best2_abort(
      c(
        "The prediction matrix would have {format(size, big.mark = ',')}
         cells.",
        "i" = "Use fewer draws with {.arg ndraws}, or fewer rows in
               {.arg newdata}?"
      ),
      class = "best2_error_bad_argument"
    )
  }
  column <- function(prefix) {
    matrix(
      vapply(
        names$suffix, function(s) draws[[paste0(prefix, s)]][rows],
        numeric(length(rows))
      ),
      nrow = length(rows)
    )
  }
  log_mean <- column("log_mu")[, index, drop = FALSE] +
    matrix(log_exposure, length(rows), length(index), byrow = TRUE)
  list(
    mean = exp(log_mean),
    phi = column("phi")[, index, drop = FALSE]
  )
}

# Posterior predictive checks of the shape of each arm (Gelman, Meng & Stern,
# 1996), from the summaries kept in the fit. Zeros: the number of zeros is
# Binomial(n, p0) with p0 = (phi / (m + phi))^phi, and `zeros_p` is
# P(zeros_rep >= zeros_obs). Dispersion: the sample variance is close to
# normal with mean k2 and variance (k4 + 2 k2^2) / n, where k2 and k4 are the
# second and fourth cumulants of the negative binomial (k2 = m + m^2 / phi;
# tests/testthat/test-count.R checks both against simulation), and
# `dispersion_p` is P(var_rep >= var_obs). Both average
# over up to 1,000 draws. Fits with exposure are not checked: their units
# differ in mean.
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
    q <- m / (m + phi)
    k2 <- m + m^2 / phi
    k4 <- phi * q * (1 + 4 * q + q^2) / (1 - q)^4
    z <- (arms$variance[k] - k2) / sqrt((k4 + 2 * k2^2) / n)
    tibble::tibble(
      arm = arms$name[k],
      zeros_observed = arms$zeros[k] / n,
      zeros_expected = mean(p0),
      zeros_p = zeros_p,
      sd_ratio = sqrt(arms$variance[k] / stats::median(k2)),
      dispersion_p = mean(stats::pnorm(z, lower.tail = FALSE))
    )
  })
  dplyr::bind_rows(out)
}
