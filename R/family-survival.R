# Time to an event: the survival family of best_fit().
#
# The outcome is the time from assignment to an event (churn, a first
# purchase), with `event` telling an event from a unit still waiting when
# the data were taken (right censoring). Each arm has a piecewise constant
# hazard over pieces of the window [0, horizon]; with a gamma prior on each
# piece's hazard the posterior is gamma, so the draws are exact.
#
# The arms are compared by the restricted mean survival time (RMST), the
# mean of min(T, horizon), the area under the survival curve up to the
# horizon (Royston & Parmar, 2013), and by survival at the horizon. Hazard
# ratios are not reported: under unobserved heterogeneity (frailty) the
# population hazard bends as frail units leave first (Koenker & Gu, 2026,
# p. 144, example 8.1), so a change that multiplies every unit's hazard by r
# shows a population hazard ratio r (1 + d A(t)) / (1 + d r A(t)) that drifts
# toward 1 over time.
#
# The fit stores each arm's RMST as its center (`mu_*`) and the SD of
# min(T, horizon) as its scale (`sigma_*`), with nu infinite, so the
# difference, lift, decisions and the effect charts work as for the other
# families. Survival at the horizon is stored as `survival_*`.

fit_survival <- function(data, outcome, group, reference, event, horizon,
                         pieces, rope, better, allocation, priors, sampler,
                         prior_only, seed, call) {
  if (priors$preset != "default" || !is.null(priors$effect)) {
    best2_abort(
      c(
        "The survival family takes the default priors only.",
        "i" = "Each arm's hazard has its own weak prior; there is no prior
               on the difference to set."
      ),
      class = "best2_error_bad_argument",
      call = call
    )
  }
  time <- data[[outcome]]
  check_outcome(time, outcome, call = call)
  if (any(time < 0)) {
    best2_abort(
      "{.var {outcome}} must hold times of zero or more.",
      class = "best2_error_outcome_type",
      call = call
    )
  }
  observed <- check_event(data, event, call = call)
  ok <- is.numeric(horizon) && length(horizon) == 1 && is.finite(horizon) &&
    horizon > 0
  if (!ok) {
    best2_abort(
      c(
        "The survival family needs a {.arg horizon}: one positive time.",
        "i" = "Means and survival are compared up to it, such as day 30 of
               a retention test. Fix it before looking at the data."
      ),
      class = "best2_error_bad_argument",
      call = call
    )
  }
  coded <- code_arms(data[[group]], group, reference, call = call)
  arms <- coded$arms
  index <- coded$index
  allocation <- check_allocation(allocation, arms, call = call)
  srm_p <- check_srm(arms, allocation)
  # Events after the horizon are censored at it.
  within <- observed & time <= horizon
  restricted <- pmin(time, horizon)
  if (!any(within)) {
    best2_abort(
      "No event happens before the horizon of {horizon}.",
      class = "best2_error_outcome_type",
      call = call
    )
  }
  breaks <- survival_breaks(restricted[within], horizon, pieces)
  table <- survival_table(restricted, within, index, breaks, nrow(arms))
  arms$events <- rowSums(table$events)
  arms$exposure <- rowSums(table$exposure)
  arms$censored <- as.numeric(tabulate(
    index[!within & time < horizon],
    nbins = nrow(arms)
  ))
  started <- Sys.time()
  hazards <- survival_draws(table, sampler, seed, prior_only)
  draws <- survival_named_draws(hazards, breaks, table, sampler$chains)
  diagnostics <- diagnose_fit(draws, NULL, nrow(arms))
  diagnostics$seconds <- as.numeric(Sys.time() - started, units = "secs")
  names <- variable_names(nrow(arms))
  structure(
    list(
      schema = fit_schema,
      family = "survival",
      draws = draws,
      arms = arms,
      contrasts = tibble::tibble(
        variable = names$difference,
        treatment = arms$name[-1],
        reference = arms$name[1]
      ),
      points = NULL,
      compression = stats::setNames(rep("pieces", nrow(arms)), arms$name),
      sample = NULL,
      quantiles = NULL,
      names = list(
        outcome = outcome, group = group,
        covariates = character(), event = event
      ),
      covariates = list(method = "none"),
      scaling = list(center = 0, scale = 1),
      horizon = horizon,
      breaks = breaks,
      pieces = table,
      hazards = lapply(hazards$rate, function(h) {
        h[unique(round(seq(1, nrow(h), length.out = 1000))), , drop = FALSE]
      }),
      rope = rope,
      better = better,
      allocation = allocation,
      srm_p = srm_p,
      priors = priors,
      sampler = sampler,
      prior_only = prior_only,
      seed = seed,
      diagnostics = diagnostics,
      stanfit = NULL,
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
}

check_event <- function(data, event, call = rlang::caller_env()) {
  if (is.null(event)) {
    return(rep(TRUE, nrow(data)))
  }
  e <- data[[event]]
  if (is.logical(e)) {
    e <- as.numeric(e)
  }
  ok <- is.numeric(e) && !anyNA(e) && all(e %in% c(0, 1))
  if (!ok) {
    best2_abort(
      c(
        "{.var {event}} must be 1 (or TRUE) for an event and 0 (or FALSE)
         for a unit still waiting when the data were taken.",
        "x" = "It has values other than 0 and 1, or missing values."
      ),
      class = "best2_error_bad_argument",
      call = call
    )
  }
  e == 1
}

# Pieces of [0, horizon] with about the same number of events: cut points
# at quantiles of the event times, at most `pieces` pieces and about ten
# events per piece.
survival_breaks <- function(times, horizon, pieces) {
  pieces <- max(1, min(pieces, floor(length(times) / 10)))
  inner <- if (pieces > 1) {
    unique(stats::quantile(times, seq_len(pieces - 1) / pieces,
      names = FALSE, type = 1
    ))
  } else {
    numeric()
  }
  inner <- inner[inner > 0 & inner < horizon]
  sort(unique(c(0, inner, horizon)))
}

# Events and time at risk of each arm (rows) in each piece (columns).
survival_table <- function(time, event, index, breaks, k) {
  j <- length(breaks) - 1
  events <- matrix(0, k, j)
  exposure <- matrix(0, k, j)
  censored <- matrix(0, k, j)
  piece <- findInterval(time, breaks, left.open = TRUE, rightmost.closed = TRUE)
  piece[piece < 1] <- 1
  for (p in seq_len(j)) {
    at_risk <- pmin(pmax(time - breaks[p], 0), breaks[p + 1] - breaks[p])
    exposure[, p] <- as.numeric(rowsum(at_risk, index, reorder = TRUE)[, 1])
    hits <- event & piece == p
    events[, p] <- as.numeric(tabulate(index[hits], nbins = k))
    lost <- !event & time < breaks[length(breaks)] & piece == p
    censored[, p] <- as.numeric(tabulate(index[lost], nbins = k))
  }
  list(
    events = events, exposure = exposure, censored = censored,
    breaks = breaks
  )
}

# Exact draws of each piece's hazard: Gamma(a + d, b + E) for a Gamma(a, b)
# prior with d events and E time at risk. The shape is 1/2, the Jeffreys
# prior of a Poisson rate, proportional to lambda^(-1/2) (Jeffreys, 1946),
# with a rate that puts its mean at the pooled hazard, so the prior is worth
# half an event in each piece. A shape of 1 / pieces, worth one event in
# all, left a density so steep at zero that power-scaling flagged the
# restricted means as sensitive to it.
survival_draws <- function(table, sampler, seed, prior_only) {
  n_draws <- sampler$chains * (sampler$iter - sampler$warmup)
  pooled <- sum(table$events) / sum(table$exposure)
  shape <- 1 / 2
  rate <- shape / pooled
  rates <- with_package_seed(seed, {
    lapply(seq_len(nrow(table$events)), function(k) {
      vapply(seq_len(ncol(table$events)), function(p) {
        if (prior_only) {
          stats::rgamma(n_draws, shape, rate)
        } else {
          stats::rgamma(
            n_draws, shape + table$events[k, p],
            rate + table$exposure[k, p]
          )
        }
      }, numeric(n_draws))
    })
  })
  rates <- lapply(rates, function(r) matrix(r, nrow = n_draws))
  list(rate = rates, shape = shape, prior_rate = rate)
}

# RMST, the SD of min(T, horizon) and survival at the horizon for each draw
# of the hazards of one arm (a matrix, draws by pieces). Within a piece from
# a to b with hazard l and survival S(a) at its start,
#   int_a^b S(t) dt = S(a) (1 - exp(-l w)) / l,  w = b - a,
#   int_a^b t S(t) dt = S(a) (a (1 - exp(-x)) / l + (1 - exp(-x) (1 + x)) / l^2)
# with x = l w; E min(T, h)^2 = 2 int_0^h t S(t) dt.
survival_summaries <- function(rate, breaks) {
  width <- diff(breaks)
  start <- breaks[-length(breaks)]
  survival <- rep(1, nrow(rate))
  area <- rep(0, nrow(rate))
  moment <- rep(0, nrow(rate))
  for (p in seq_len(ncol(rate))) {
    l <- rate[, p]
    x <- l * width[p]
    first <- ifelse(x < 1e-8, width[p] * (1 - x / 2), -expm1(-x) / l)
    second <- ifelse(x < 1e-4,
      width[p]^2 * (1 / 2 - x / 3 + x^2 / 8),
      (-expm1(-x) - x * exp(-x)) / l^2
    )
    area <- area + survival * first
    moment <- moment + 2 * survival * (start[p] * first + second)
    survival <- survival * exp(-x)
  }
  list(
    rmst = area,
    sd = sqrt(pmax(moment - area^2, 0)),
    survival = survival
  )
}

survival_named_draws <- function(hazards, breaks, table, chains) {
  k <- length(hazards$rate)
  names <- variable_names(k)
  parts <- lapply(hazards$rate, survival_summaries, breaks = breaks)
  variables <- list()
  for (j in seq_len(k)) {
    variables[[names$mu[j]]] <- parts[[j]]$rmst
    variables[[names$sigma[j]]] <- parts[[j]]$sd
  }
  for (j in seq_len(k - 1)) {
    variables[[names$difference[j]]] <- parts[[j + 1]]$rmst - parts[[1]]$rmst
    name <- if (k == 2) {
      "survival_difference"
    } else {
      paste0("survival_difference[", j, "]")
    }
    variables[[name]] <- parts[[j + 1]]$survival - parts[[1]]$survival
  }
  for (j in seq_len(k)) {
    variables[[paste0("survival", names$suffix[j])]] <- parts[[j]]$survival
  }
  n_draws <- length(parts[[1]]$rmst)
  variables$nu <- rep(Inf, n_draws)
  lprior <- rep(0, n_draws)
  log_lik <- rep(0, n_draws)
  for (j in seq_len(k)) {
    rate <- hazards$rate[[j]]
    for (p in seq_len(ncol(rate))) {
      lprior <- lprior + stats::dgamma(rate[, p], hazards$shape,
        hazards$prior_rate,
        log = TRUE
      )
      log_lik <- log_lik + table$events[j, p] * log(rate[, p]) -
        rate[, p] * table$exposure[j, p]
    }
  }
  variables$lprior <- lprior
  variables$log_lik <- log_lik
  do.call(posterior::draws_df, c(variables, list(.nchains = chains)))
}

# Kaplan-Meier restricted mean: the area under the Kaplan-Meier curve up to
# the horizon. The risk set at each event time comes from one sort, so the
# cost is O(n log n).
km_rmst <- function(time, event, horizon) {
  time <- pmin(time, horizon)
  event <- event & time < horizon
  times <- sort(unique(time[event]))
  if (length(times) == 0) {
    return(horizon)
  }
  deaths <- tabulate(match(time[event], times), nbins = length(times))
  at_risk <- length(time) - findInterval(times, sort(time), left.open = TRUE)
  survival <- cumprod(1 - deaths / at_risk)
  sum(c(1, survival) * diff(c(0, times, horizon)))
}

# Grouped jackknife standard error of the Kaplan-Meier RMST: the units are
# split into up to 200 groups at random (seed 11) and each is left out in
# turn. Royston & Parmar (2013) list the jackknife among the estimators of
# RMST from trial data.
km_rmst_jackknife <- function(time, event, horizon, groups = 200) {
  n <- length(time)
  g <- min(groups, n)
  split <- with_package_seed(11, sample(rep_len(seq_len(g), n)))
  leave_out <- vapply(seq_len(g), function(i) {
    keep <- split != i
    km_rmst(time[keep], event[keep], horizon)
  }, numeric(1))
  list(
    estimate = km_rmst(time, event, horizon),
    se = sqrt((g - 1) / g * sum((leave_out - mean(leave_out))^2))
  )
}

# Survival curve draws of one arm at `times` (draws by times).
survival_curve <- function(rate, breaks, times) {
  width <- diff(breaks)
  cumulative <- cbind(0, t(apply(sweep(rate, 2, width, "*"), 1, cumsum)))
  if (ncol(rate) == 1) {
    cumulative <- cbind(0, rate[, 1] * width)
  }
  piece <- findInterval(times, breaks, rightmost.closed = TRUE)
  piece[piece < 1] <- 1
  piece[piece > ncol(rate)] <- ncol(rate)
  vapply(seq_along(times), function(i) {
    p <- piece[i]
    exp(-(cumulative[, p] + rate[, p] * (times[i] - breaks[p])))
  }, numeric(nrow(rate)))
}

# Hazard draws, arm index and times of each row of `newdata` for the
# predictions, from the up to 1,000 draws of the hazards the fit keeps.
survival_rows <- function(object, newdata, ndraws) {
  hazards <- object$hazards
  at <- prediction_rows(object, newdata, ndraws, total = nrow(hazards[[1]]))
  time <- if (!is.null(newdata)) newdata[[object$names$outcome]]
  list(
    rows = at$rows, index = at$index, time = time,
    event = if (!is.null(time)) check_event(newdata, object$names$event),
    rate = lapply(hazards, function(h) h[at$rows, , drop = FALSE])
  )
}

# Draws by rows of min(T, horizon), simulated by inverting the cumulative
# hazard at an exponential draw.
survival_predict <- function(object, newdata, ndraws) {
  parts <- survival_rows(object, newdata, ndraws)
  breaks <- object$breaks
  width <- diff(breaks)
  out <- matrix(object$horizon, length(parts$rows), length(parts$index))
  for (k in unique(parts$index)) {
    cols <- which(parts$index == k)
    rate <- parts$rate[[k]]
    target <- matrix(
      stats::rexp(length(parts$rows) * length(cols)),
      length(parts$rows)
    )
    cumulative <- 0
    done <- matrix(FALSE, length(parts$rows), length(cols))
    for (p in seq_len(ncol(rate))) {
      piece <- rate[, p] * width[p]
      hit <- !done & target <= cumulative + piece
      time <- breaks[p] + (target - cumulative) / rate[, p]
      out[, cols][hit] <- time[hit]
      done <- done | hit
      cumulative <- cumulative + piece
    }
  }
  out
}

# Log likelihood of each row for each draw: log hazard at an event within
# the horizon, minus the cumulative hazard up to min(time, horizon).
survival_log_lik <- function(object, newdata, ndraws) {
  parts <- survival_rows(object, newdata, ndraws)
  if (is.null(parts$time)) {
    best2_abort(
      "{.arg newdata} must have the outcome column
       {.var {object$names$outcome}}.",
      class = "best2_error_missing_column"
    )
  }
  breaks <- object$breaks
  time <- pmin(parts$time, object$horizon)
  event <- parts$event & parts$time <= object$horizon
  piece <- findInterval(time, breaks,
    left.open = TRUE,
    rightmost.closed = TRUE
  )
  piece[piece < 1] <- 1
  out <- matrix(0, length(parts$rows), length(time))
  for (i in seq_along(time)) {
    rate <- parts$rate[[parts$index[i]]]
    exposure <- pmin(pmax(time[i] - breaks[-length(breaks)], 0), diff(breaks))
    out[, i] <- -drop(rate %*% exposure) +
      if (event[i]) log(rate[, piece[i]]) else 0
  }
  out
}

# References ----------------------------------------------------------------
#
# Jeffreys, H. (1946). An invariant form for the prior probability in
# estimation problems. Proceedings of the Royal Society of London. Series A,
# 186(1007), 453-461. https://doi.org/10.1098/rspa.1946.0056
#
# Koenker, R., & Gu, J. (2026). Empirical Bayes: Some tools, rules and duals.
# Cambridge University Press.
#
# Royston, P., & Parmar, M. K. B. (2013). Restricted mean survival time: An
# alternative to the hazard ratio for the design and analysis of randomized
# trials with a time-to-event outcome. BMC Medical Research Methodology, 13,
# 152. https://doi.org/10.1186/1471-2288-13-152
