# Time to an event: the survival family of best_fit().
#
# The outcome is the time from assignment to an event (churn, a first
# purchase), with `event` telling an event from a unit still waiting when
# the data were taken (right censoring). The survival curve of each arm takes
# no shape: it has a beta process prior (Hjort, 1990), so the share of the
# units at risk that have the event at each event time has a beta posterior and
# the draws are exact. The prior weighs as half a unit that follows the pooled
# curve of all arms. Its limit without prior is the Bayesian bootstrap for
# censored data (Lo, 1993), centred at the Kaplan-Meier curve.
#
# The first versions used a constant hazard over at most 20 pieces of the
# window. Inside a piece the hazard can rise, and with a rising hazard (a
# Weibull distribution with shape 4) the 95% interval of the difference held
# the truth in 27% of the tests with 5,000 units per arm, and more units made
# it worse. See validation/survival-family.R.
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
  warn_horizon(restricted, within, index, horizon, arms$name)
  # Events and censoring by pieces of the window, for the checks.
  breaks <- survival_breaks(restricted[within], horizon, pieces)
  table <- survival_table(restricted, within, index, breaks, nrow(arms))
  arms$events <- rowSums(table$events)
  arms$exposure <- rowSums(table$exposure)
  arms$censored <- as.numeric(tabulate(
    index[!within & time < horizon],
    nbins = nrow(arms)
  ))
  started <- Sys.time()
  curve <- survival_model(restricted, within, index, horizon, nrow(arms))
  steps <- survival_draws(curve, sampler, seed, prior_only)
  draws <- survival_named_draws(steps, curve, sampler$chains)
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
      pieces = table,
      curve = curve,
      # Up to 1,000 draws of the curves, for the charts and predictions.
      steps = lapply(steps, function(s) {
        rows <- unique(round(seq(1, nrow(s$step), length.out = 1000)))
        list(step = s$step[rows, , drop = FALSE], tail = s$tail[rows])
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

# The time after the last unit seen is not in the data.
warn_horizon <- function(time, event, index, horizon, names,
                         call = rlang::caller_env()) {
  last <- vapply(seq_along(names), function(k) {
    max(time[index == k])
  }, numeric(1))
  waiting <- vapply(seq_along(names), function(k) {
    any(index == k & !event & time == last[k])
  }, logical(1))
  short <- last < horizon & waiting
  if (!any(short)) {
    return(invisible())
  }
  arm <- which(short)[which.min(last[short])]
  best2_warn(
    c(
      "No unit of {.val {names[arm]}} was followed up to the horizon of
       {horizon}: the last one was seen at {signif(last[arm], 3)}.",
      "x" = "What happens after that is a guess, not data.",
      "i" = "Use a {.arg horizon} of at most {signif(min(last[short]), 3)}, or
             wait until some units of every arm reach {horizon}."
    ),
    class = "best2_warning_horizon",
    call = call
  )
}

# The steps of the curves. Each event time of any arm is a step: there the
# survival of arm k falls by the share of its units at risk that have the
# event. With more than `groups` event times, neighbors are joined in groups
# with about the same number of events. The share of a group is the fall of
# the arm's Kaplan-Meier curve over it, its number at risk is the one that
# gives a beta distribution the same mean for the events seen, and the fall
# inside the group follows the shape of the Kaplan-Meier curve.
#
# For each arm: events, number at risk and the prior share of each step, and
# the integrals over the step of F(t) and t F(t), where F goes from 0 to 1 as
# the events of the group happen. They are 0 when all happen at the end.
survival_model <- function(time, event, index, horizon, k, groups = 100) {
  times <- sort(unique(time[event]))
  grouped <- length(times) > groups
  end <- if (grouped) {
    unique(stats::quantile(times, seq_len(groups) / groups,
      names = FALSE, type = 1
    ))
  } else {
    times
  }
  grid <- list(
    times = times, grouped = grouped,
    start = c(0, end[-length(end)]), end = end,
    group = findInterval(times, end, left.open = TRUE) + 1
  )
  pooled <- survival_steps(time, event, grid)
  arms <- lapply(seq_len(k), function(j) {
    own <- index == j
    steps <- survival_steps(time[own], event[own], grid)
    empty <- is.na(steps$area)
    steps$area[empty] <- pooled$area[empty]
    steps$moment[empty] <- pooled$moment[empty]
    steps$prior <- pooled$share
    # Units at risk when the step begins that don't have their event in it.
    first <- times[!duplicated(grid$group)]
    steps$passed <- sum(own) -
      findInterval(first, sort(time[own]), left.open = TRUE) - steps$events
    steps
  })
  list(
    start = grid$start, end = end, grouped = grouped,
    first = times[!duplicated(grid$group)], horizon = horizon, arms = arms,
    tail = survival_tail(time, event, index, horizon, k)
  )
}

survival_steps <- function(time, event, grid) {
  events <- tabulate(match(time[event], grid$times),
    nbins = length(grid$times)
  )
  risk <- length(time) - findInterval(grid$times, sort(time), left.open = TRUE)
  share <- ifelse(risk > 0, events / pmax(risk, 1), 0)
  if (!grid$grouped) {
    return(data.frame(
      events = events, risk = risk, share = share, area = 0, moment = 0
    ))
  }
  members <- split(seq_along(grid$times), grid$group)
  rows <- vapply(seq_along(members), function(g) {
    i <- members[[g]]
    left <- cumprod(1 - share[i])
    fall <- 1 - left[length(left)]
    total <- sum(events[i])
    if (total == 0) {
      return(c(0, risk[i[1]], 0, NA, NA))
    }
    shape <- (1 - left) / fall
    t <- grid$times[i]
    after <- c(t[-1], grid$end[g])
    c(
      total, total / fall, fall, sum(shape * (after - t)),
      sum(shape * (after^2 - t^2) / 2)
    )
  }, numeric(5))
  data.frame(
    events = rows[1, ], risk = rows[2, ], share = rows[3, ],
    area = rows[4, ], moment = rows[5, ]
  )
}

# Past the last unit seen the curve goes on with a constant hazard, that of
# the arm after the third quartile of the event times, with the Jeffreys
# prior of a rate (Jeffreys, 1946) centred at the pooled hazard there.
survival_tail <- function(time, event, index, horizon, k) {
  seen <- max(time)
  if (seen >= horizon) {
    return(list(from = horizon))
  }
  cut <- stats::quantile(time[event], 0.75, names = FALSE, type = 1)
  # The events at the quartile itself count, so there is always one.
  late <- event & time >= cut
  exposure <- pmax(time - cut, 0)
  by_arm <- function(x) {
    vapply(seq_len(k), function(j) sum(x[index == j]), numeric(1))
  }
  list(
    from = seen, events = by_arm(late), exposure = by_arm(exposure),
    hazard = sum(late) / max(sum(exposure), seen / length(time))
  )
}

# Draws of the steps of each arm: Beta(c p + d, c (1 - p) + n - d) with d
# events, n units at risk, the pooled share p and a prior worth c units
# (Hjort, 1990).
survival_draws <- function(curve, sampler, seed, prior_only,
                           weight = defaults$survival_weight) {
  n_draws <- sampler$chains * (sampler$iter - sampler$warmup)
  with_package_seed(seed, {
    lapply(seq_along(curve$arms), function(k) {
      arm <- curve$arms[[k]]
      events <- if (prior_only) 0 else arm$events
      others <- if (prior_only) 0 else pmax(arm$risk - arm$events, 0)
      step <- matrix(stats::rbeta(
        n_draws * nrow(arm),
        rep(weight * arm$prior + events, each = n_draws),
        rep(weight * (1 - arm$prior) + others, each = n_draws)
      ), n_draws)
      tail <- if (curve$tail$from < curve$horizon) {
        seen <- if (prior_only) 0 else 1
        stats::rgamma(
          n_draws, 1 / 2 + seen * curve$tail$events[k],
          1 / 2 / curve$tail$hazard + seen * curve$tail$exposure[k]
        )
      } else {
        rep(NA_real_, n_draws)
      }
      list(step = step, tail = tail)
    })
  })
}

# RMST, the SD of min(T, horizon) and survival at the horizon for each draw.
# Over the step from a to b with survival S at its start and fall H,
#   int_a^b S(t) dt = S (b - a - H int_a^b F(t) dt)
#   int_a^b t S(t) dt = S ((b^2 - a^2) / 2 - H int_a^b t F(t) dt)
# and E min(T, h)^2 = 2 int_0^h t S(t) dt. After the last step the curve is
# flat up to the last unit seen, and exponential after it.
survival_summaries <- function(draws, curve, k) {
  arm <- curve$arms[[k]]
  start <- curve$start
  end <- curve$end
  survival <- rep(1, nrow(draws$step))
  area <- moment <- rep(0, nrow(draws$step))
  for (g in seq_along(end)) {
    fall <- draws$step[, g]
    area <- area + survival * (end[g] - start[g] - fall * arm$area[g])
    moment <- moment + survival *
      ((end[g]^2 - start[g]^2) / 2 - fall * arm$moment[g])
    survival <- survival * (1 - fall)
  }
  last <- end[length(end)]
  from <- curve$tail$from
  area <- area + survival * (from - last)
  moment <- moment + survival * (from^2 - last^2) / 2
  if (from < curve$horizon) {
    l <- draws$tail
    x <- l * (curve$horizon - from)
    first <- -expm1(-x) / l
    area <- area + survival * first
    moment <- moment + survival *
      (from * first + (-expm1(-x) - x * exp(-x)) / l^2)
    survival <- survival * exp(-x)
  }
  list(
    rmst = area,
    sd = sqrt(pmax(2 * moment - area^2, 0)),
    survival = survival
  )
}

# Log likelihood and log prior of the steps. The prior is written as the
# likelihood of its pseudo-units, so power-scaling it changes their number.
step_density <- function(step, events, others) {
  step <- pmin(pmax(step, 1e-300), 1 - 1e-16)
  drop(log(step) %*% events + log1p(-step) %*% others)
}

survival_named_draws <- function(steps, curve, chains,
                                 weight = defaults$survival_weight) {
  k <- length(steps)
  names <- variable_names(k)
  parts <- lapply(seq_len(k), function(j) {
    survival_summaries(steps[[j]], curve, j)
  })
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
  variables$nu <- rep(Inf, length(parts[[1]]$rmst))
  variables$lprior <- Reduce(`+`, lapply(seq_len(k), function(j) {
    prior <- curve$arms[[j]]$prior
    step_density(steps[[j]]$step, weight * prior, weight * (1 - prior))
  }))
  variables$log_lik <- Reduce(`+`, lapply(seq_len(k), function(j) {
    arm <- curve$arms[[j]]
    step_density(
      steps[[j]]$step, arm$events, pmax(arm$risk - arm$events, 0)
    )
  }))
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

# Survival curve draws of one arm at `times` (draws by times). Inside a group
# of events the curve is drawn as a line.
survival_curve <- function(draws, curve, times) {
  end <- curve$end
  steps <- draws$step
  for (g in seq_len(ncol(steps))) {
    steps[, g] <- if (g == 1) {
      1 - steps[, g]
    } else {
      steps[, g - 1] * (1 - steps[, g])
    }
  }
  at_end <- cbind(1, steps)
  passed <- findInterval(times, end)
  vapply(seq_along(times), function(i) {
    g <- passed[i]
    now <- at_end[, g + 1]
    if (curve$grouped && g < length(end)) {
      from <- curve$start[g + 1]
      share <- (times[i] - from) / (end[g + 1] - from)
      now <- now + share * (at_end[, g + 2] - now)
    }
    if (times[i] > curve$tail$from) {
      now <- now * exp(-draws$tail * (times[i] - curve$tail$from))
    }
    now
  }, numeric(nrow(steps)))
}

# Draws, arm index and times of each row of `newdata` for the predictions,
# from the up to 1,000 draws of the curves the fit keeps.
survival_rows <- function(object, newdata, ndraws) {
  at <- prediction_rows(object, newdata, ndraws,
    total = nrow(object$steps[[1]]$step)
  )
  time <- if (!is.null(newdata)) newdata[[object$names$outcome]]
  list(
    rows = at$rows, index = at$index, time = time,
    event = if (!is.null(time)) check_event(newdata, object$names$event),
    steps = lapply(object$steps, function(s) {
      list(step = s$step[at$rows, , drop = FALSE], tail = s$tail[at$rows])
    })
  )
}

# Draws by rows of min(T, horizon), simulated by inverting the survival curve
# at a uniform draw. An event inside a group of events is placed at the mean
# time of the group's events.
survival_predict <- function(object, newdata, ndraws) {
  parts <- survival_rows(object, newdata, ndraws)
  curve <- object$curve
  tail <- curve$tail$from
  n <- length(parts$rows)
  out <- matrix(object$horizon, n, length(parts$index))
  for (k in unique(parts$index)) {
    cols <- which(parts$index == k)
    step <- parts$steps[[k]]$step
    level <- matrix(stats::runif(n * length(cols)), n)
    values <- matrix(object$horizon, n, length(cols))
    place <- curve$end - curve$arms[[k]]$area
    survival <- rep(1, n)
    for (g in seq_along(place)) {
      after <- survival * (1 - step[, g])
      values[level < survival & level >= after] <- place[g]
      survival <- after
    }
    if (tail < object$horizon) {
      time <- tail - log(level / survival) / parts$steps[[k]]$tail
      hit <- level < survival & time < object$horizon
      values[hit] <- time[hit]
    }
    out[, cols] <- values
  }
  out
}

# Log likelihood of each row for each draw: the log share that has the event
# at the unit's step, and log(1 - share) at each step it passed at risk. In a
# group of events the units censored inside it are at risk for a part, so each
# unit that passes counts as the mean of them, and the rows add up to the
# `log_lik` of the draws.
survival_log_lik <- function(object, newdata, ndraws) {
  parts <- survival_rows(object, newdata, ndraws)
  if (is.null(parts$time)) {
    best2_abort(
      "{.arg newdata} must have the outcome column
       {.var {object$names$outcome}}.",
      class = "best2_error_missing_column"
    )
  }
  curve <- object$curve
  time <- pmin(parts$time, object$horizon)
  event <- parts$event & parts$time <= object$horizon
  out <- matrix(0, length(parts$rows), length(time))
  for (k in unique(parts$index)) {
    cols <- which(parts$index == k)
    arm <- curve$arms[[k]]
    step <- pmin(pmax(parts$steps[[k]]$step, 1e-300), 1 - 1e-16)
    at_risk <- outer(time[cols], curve$first, `>=`)
    group <- findInterval(time[cols], curve$end, left.open = TRUE) + 1
    had <- outer(group, seq_along(curve$end), `==`) & event[cols]
    passed <- at_risk & !had
    each <- pmax(arm$risk - arm$events, 0) / pmax(arm$passed, 1)
    out[, cols] <- log(step) %*% t(had) +
      log1p(-step) %*% (t(passed) * each)
  }
  out
}

# References ----------------------------------------------------------------
#
# Hjort, N. L. (1990). Nonparametric Bayes estimators based on beta processes
# in models for life history data. The Annals of Statistics, 18(3),
# 1259-1294. https://doi.org/10.1214/aos/1176347749
#
# Jeffreys, H. (1946). An invariant form for the prior probability in
# estimation problems. Proceedings of the Royal Society of London. Series A,
# 186(1007), 453-461. https://doi.org/10.1098/rspa.1946.0056
#
# Koenker, R., & Gu, J. (2026). Empirical Bayes: Some tools, rules and duals.
# Cambridge University Press.
#
# Lo, A. Y. (1993). A Bayesian bootstrap for censored data. The Annals of
# Statistics, 21(1), 100-123. https://doi.org/10.1214/aos/1176349017
#
# Royston, P., & Parmar, M. K. B. (2013). Restricted mean survival time: An
# alternative to the hazard ratio for the design and analysis of randomized
# trials with a time-to-event outcome. BMC Medical Research Methodology, 13,
# 152. https://doi.org/10.1186/1471-2288-13-152
